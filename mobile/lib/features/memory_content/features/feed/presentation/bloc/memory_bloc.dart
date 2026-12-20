import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/cache/app_audio_cache_manager.dart';
import 'package:mobile/core/cache/app_image_cache_manager.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/services/app_audio_player_service.dart';
import '../../domain/entities/memory_content.dart';
import '../../domain/usecases/create_memory_usecase.dart';
import '../../domain/usecases/delete_memory_usecase.dart';
import '../../domain/usecases/get_patient_memories_usecase.dart';
import '../../domain/usecases/update_memory_usecase.dart';
import 'memory_event.dart';
import 'memory_state.dart';

@injectable
class MemoryBloc extends Bloc<MemoryEvent, MemoryState> {
  final GetPatientMemoriesUseCase _getMemoriesUseCase;
  final DeleteMemoryUseCase _deleteMemoryUseCase;
  final CreateMemoryUseCase _createMemoryUseCase;
  final UpdateMemoryUseCase _updateMemoryUseCase;
  final AppAudioPlayerService _audioPlayerService;

  DateTime? _lastFetchedAt;
  bool _isRefreshing = false;
  String? _uploaderId;

  MemoryBloc(
    this._getMemoriesUseCase,
    this._deleteMemoryUseCase,
    this._createMemoryUseCase,
    this._updateMemoryUseCase,
    this._audioPlayerService,
  ) : super(MemoryInitial()) {
    on<LoadMemories>(_onLoadMemories);
    on<RefreshMemories>(_onRefreshMemories);
    on<RefreshMemoriesIfStale>(_onRefreshMemoriesIfStale);
    on<DeleteMemory>(_onDeleteMemory);
    on<CreateMemory>(_onCreateMemory);
    on<UpdateMemory>(_onUpdateMemory);
    on<AddMemoryContentEvent>(_onAddMemoryDirectly);
    on<RemoveMemoryLocally>(_onRemoveMemoryLocally);
  }

  Future<void> _onLoadMemories(
    LoadMemories event,
    Emitter<MemoryState> emit,
  ) async {
    emit(MemoryLoading());
    _uploaderId = event.uploaderId;
    try {
      final memories = await _getMemoriesUseCase(
        event.patientId,
        uploaderId: event.uploaderId,
      );
      _trackMemoryUploaderAvatars(memories);
      _lastFetchedAt = DateTime.now();
      emit(
        MemoryLoaded(
          memories: memories,
          patientId: event.patientId,
          currentUserId: event.currentUserId,
          isPrimaryAdmin: event.isPrimaryAdmin,
        ),
      );
    } catch (e, stack) {
      final handled = ErrorHandler.handle(
        e,
        source: 'MemoryBloc._onLoadMemories',
        stackTrace: stack,
      );
      emit(MemoryError(handled.message));
    }
  }

  Future<void> _onRefreshMemories(
    RefreshMemories event,
    Emitter<MemoryState> emit,
  ) async {
    if (_isRefreshing) return;

    String? targetPatientId = event.patientId;
    String? currentUserId = event.currentUserId;
    bool? isPrimaryAdmin = event.isPrimaryAdmin;
    final targetUploaderId = event.uploaderId ?? _uploaderId;
    _uploaderId = targetUploaderId;

    final previousState = state is MemoryLoaded ? state as MemoryLoaded : null;
    final previousUploaderId = _uploaderId;

    if (previousState != null) {
      targetPatientId ??= previousState.patientId;
      currentUserId ??= previousState.currentUserId;
      isPrimaryAdmin ??= previousState.isPrimaryAdmin;
    }

    if (targetPatientId == null || targetPatientId.isEmpty) {
      return;
    }

    final bool isSilent = event.silent && state is MemoryLoaded;
    if (!isSilent) {
      emit(MemoryLoading());
    }

    _isRefreshing = true;
    try {
      final memories = await _getMemoriesUseCase(
        targetPatientId,
        uploaderId: targetUploaderId,
      );
      _trackMemoryUploaderAvatars(memories);
      _lastFetchedAt = DateTime.now();

      if (previousState != null &&
          previousState.patientId == targetPatientId &&
          previousUploaderId == targetUploaderId) {
        final newIds = memories.map((m) => m.id).toSet();
        for (final oldMemory in previousState.memories) {
          if (!newIds.contains(oldMemory.id)) {
            _evictMemoryMedia(oldMemory);
          }
        }
      }

      emit(
        MemoryLoaded(
          memories: memories,
          patientId: targetPatientId,
          currentUserId: currentUserId ?? '',
          isPrimaryAdmin: isPrimaryAdmin ?? false,
        ),
      );
    } catch (e, stack) {
      if (!isSilent) {
        final handled = ErrorHandler.handle(
          e,
          source: 'MemoryBloc._onRefreshMemories',
          stackTrace: stack,
        );
        emit(MemoryError(handled.message));
      }
    } finally {
      _isRefreshing = false;
    }
  }

  void _onRefreshMemoriesIfStale(
    RefreshMemoriesIfStale event,
    Emitter<MemoryState> emit,
  ) {
    if (state is MemoryLoading || _isRefreshing) return;

    final currentState = state;
    if (currentState is! MemoryLoaded ||
        currentState.patientId != event.patientId) {
      add(
        LoadMemories(
          patientId: event.patientId,
          currentUserId: event.currentUserId,
          isPrimaryAdmin: event.isPrimaryAdmin,
        ),
      );
      return;
    }

    if (_lastFetchedAt != null &&
        DateTime.now().difference(_lastFetchedAt!) < event.staleDuration) {
      return;
    }

    add(
      RefreshMemories(
        patientId: event.patientId,
        currentUserId: event.currentUserId,
        isPrimaryAdmin: event.isPrimaryAdmin,
        silent: true,
      ),
    );
  }

  void _onAddMemoryDirectly(
    AddMemoryContentEvent event,
    Emitter<MemoryState> emit,
  ) {
    if (state is MemoryLoaded) {
      final currentState = state as MemoryLoaded;
      final updatedMemories = [event.memory, ...currentState.memories];
      emit(currentState.copyWith(memories: updatedMemories));
    }
  }

  void _onRemoveMemoryLocally(
    RemoveMemoryLocally event,
    Emitter<MemoryState> emit,
  ) {
    // Listeden yerel olarak kaldırılan anı o sırada çalıyorsa sesi durdur.
    unawaited(_audioPlayerService.stopIfActive(event.memoryId));
    if (state is MemoryLoaded) {
      final currentState = state as MemoryLoaded;
      final updatedMemories = currentState.memories
          .where((m) => m.id != event.memoryId)
          .toList();
      emit(currentState.copyWith(memories: updatedMemories));
    }
  }

  Future<void> _onDeleteMemory(
    DeleteMemory event,
    Emitter<MemoryState> emit,
  ) async {
    final currentState = state;
    if (currentState is MemoryLoaded) {
      emit(currentState.copyWith(isActionInProgress: true));
      try {
        await _deleteMemoryUseCase(event.memoryId);
        // Silinen anı o sırada çalıyorsa sesi durdur ve kayıtlı pozisyonunu temizle.
        unawaited(_audioPlayerService.stopIfActive(event.memoryId));

        for (final m in currentState.memories) {
          if (m.id == event.memoryId) {
            _evictMemoryMedia(m);
            break;
          }
        }

        // Başarıyla silindikten sonra listeyi güncelle
        final updatedMemories = currentState.memories
            .where((m) => m.id != event.memoryId)
            .toList();
        emit(
          MemoryOperationSuccess(
            memories: updatedMemories,
            patientId: currentState.patientId,
            currentUserId: currentState.currentUserId,
            isPrimaryAdmin: currentState.isPrimaryAdmin,
            isActionInProgress: false,
            message: 'Anı başarıyla silindi.',
          ),
        );
      } catch (e, stack) {
        emit(currentState.copyWith(isActionInProgress: false));
        final handled = ErrorHandler.handle(
          e,
          source: 'MemoryBloc._onDeleteMemory',
          stackTrace: stack,
        );
        emit(MemoryError(handled.message));
      }
    }
  }

  Future<void> _onCreateMemory(
    CreateMemory event,
    Emitter<MemoryState> emit,
  ) async {
    final currentState = state;
    final currentUserId =
        (event.uploaderId != null && event.uploaderId!.isNotEmpty)
        ? event.uploaderId!
        : (currentState is MemoryLoaded ? currentState.currentUserId : '');

    if (currentState is MemoryLoaded) {
      emit(currentState.copyWith(isActionInProgress: true));
    } else {
      emit(MemoryLoading());
    }

    try {
      final newMemory = await _createMemoryUseCase(
        file: event.file,
        patientId: event.patientId,
        contentType: event.contentType,
        title: event.title,
        description: event.description,
        relationship: event.relationship,
        uploaderId: currentUserId,
      );

      if (currentState is MemoryLoaded) {
        final updatedMemories = [newMemory, ...currentState.memories];
        emit(
          MemoryOperationSuccess(
            memories: updatedMemories,
            patientId: currentState.patientId,
            currentUserId: currentState.currentUserId,
            isPrimaryAdmin: currentState.isPrimaryAdmin,
            isActionInProgress: false,
            message: 'Anı başarıyla paylaşıldı.',
          ),
        );
      } else {
        emit(
          MemoryOperationSuccess(
            memories: [newMemory],
            patientId: event.patientId,
            currentUserId: currentUserId,
            isPrimaryAdmin: false,
            isActionInProgress: false,
            message: 'Anı başarıyla paylaşıldı.',
          ),
        );
      }
    } catch (e, stack) {
      if (currentState is MemoryLoaded) {
        emit(currentState.copyWith(isActionInProgress: false));
      }
      final handled = ErrorHandler.handle(
        e,
        source: 'MemoryBloc._onCreateMemory',
        stackTrace: stack,
      );
      emit(MemoryError(handled.message));
    }
  }

  Future<void> _onUpdateMemory(
    UpdateMemory event,
    Emitter<MemoryState> emit,
  ) async {
    final currentState = state;
    if (currentState is MemoryLoaded) {
      emit(currentState.copyWith(isActionInProgress: true));
    } else {
      emit(MemoryLoading());
    }

    try {
      final updatedMemory = await _updateMemoryUseCase(
        event.memoryId,
        patientId: event.patientId,
        newFile: event.newFile,
        removeExistingFile: event.removeExistingFile,
        title: event.title,
        description: event.description,
        relationship: event.relationship,
      );

      if (currentState is MemoryLoaded) {
        for (final previous in currentState.memories) {
          if (previous.id == updatedMemory.id &&
              previous.fileUrl.trim().isNotEmpty &&
              previous.fileUrl.trim() != updatedMemory.fileUrl.trim()) {
            _evictMemoryMedia(previous);
            break;
          }
        }

        final updatedMemories = currentState.memories
            .map((m) => m.id == updatedMemory.id ? updatedMemory : m)
            .toList();
        emit(
          MemoryOperationSuccess(
            memories: updatedMemories,
            patientId: currentState.patientId,
            currentUserId: currentState.currentUserId,
            isPrimaryAdmin: currentState.isPrimaryAdmin,
            isActionInProgress: false,
            message: 'Anı başarıyla güncellendi.',
          ),
        );
      } else {
        emit(
          MemoryOperationSuccess(
            memories: [updatedMemory],
            patientId: event.patientId,
            currentUserId: updatedMemory.uploaderId,
            isPrimaryAdmin: false,
            isActionInProgress: false,
            message: 'Anı başarıyla güncellendi.',
          ),
        );
      }
    } catch (e, stack) {
      if (currentState is MemoryLoaded) {
        emit(currentState.copyWith(isActionInProgress: false));
      }
      final handled = ErrorHandler.handle(
        e,
        source: 'MemoryBloc._onUpdateMemory',
        stackTrace: stack,
      );
      emit(MemoryError(handled.message));
    }
  }

  void _evictMemoryMedia(MemoryContent memory) {
    if (memory.fileUrl.trim().isEmpty) return;
    if (memory.contentType == MemoryContentType.voice) {
      unawaited(AppAudioCacheManager.evictUrl(memory.fileUrl));
    } else {
      unawaited(AppImageCacheManager.evictUrl(memory.fileUrl));
    }
  }

  void _trackMemoryUploaderAvatars(List<MemoryContent> memories) {
    for (final m in memories) {
      AppImageCacheManager.trackProfilePhotoUrl(
        m.uploaderId,
        m.uploaderProfilePhotoUrl,
      );
    }
  }
}
