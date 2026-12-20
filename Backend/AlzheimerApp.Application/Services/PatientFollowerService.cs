using AlzheimerApp.Application.DTOs.Alerts;
using AlzheimerApp.Application.DTOs.Followers;
using AlzheimerApp.Application.DTOs.MedicineLogs;
using AlzheimerApp.Application.Interfaces.Repositories;
using AlzheimerApp.Application.Interfaces.Services;
using AlzheimerApp.Domain.Entities;
using AlzheimerApp.Domain.Enums;
using AlzheimerApp.Application.Common;

namespace AlzheimerApp.Application.Services;

public class PatientFollowerService : IPatientFollowerService
{
    private readonly IPatientFollowerRepository _followerRepository;
    private readonly IPatientInviteRepository _inviteRepository;
    private readonly IUserRepository _userRepository;
    private readonly ILocationLogRepository _locationRepository;
    private readonly IAlertHistoryRepository _alertRepository;
    private readonly IMedicineLogService _medicineLogService;
    private readonly INotificationService _notificationService;
    private readonly ISafeZoneRepository _safeZoneRepository;

    // FCM data "type" values for care team changes. The app only needs to re-fetch /api/Follower/my-patients.
    public const string PushTypeRoleUpdated = "ROLE_UPDATED";
    public const string PushTypeCareTeamRemoved = "CARE_TEAM_REMOVED";


    /// <summary>
    /// Silent push to the whole care team (and the patient) after ANY team change, so open screens refresh:
    /// data <c>{ type: NETWORK_UPDATED, patientId, change }</c>. Nothing is shown to the user.
    /// </summary>
    public const string PushTypeNetworkUpdated = "NETWORK_UPDATED";
    private const int MaxRelationshipLength = 50;
    public const string PushTypeCareTeamJoined = "CARE_TEAM_JOINED";

    public PatientFollowerService(
            IPatientFollowerRepository followerRepository,
            IPatientInviteRepository inviteRepository,
            IUserRepository userRepository,
            ILocationLogRepository locationRepository,
            IAlertHistoryRepository alertRepository,
            IMedicineLogService medicineLogService,
            INotificationService notificationService,
            ISafeZoneRepository safeZoneRepository)
    {
        _followerRepository = followerRepository;
        _inviteRepository = inviteRepository;
        _userRepository = userRepository;
        _locationRepository = locationRepository;
        _alertRepository = alertRepository;
        _medicineLogService = medicineLogService;
        _notificationService = notificationService;
        _safeZoneRepository = safeZoneRepository;
    }

    /// <summary>Best-effort push to one user; a notification failure never fails the team operation.</summary>
    private async Task TryNotifyUserAsync(Guid userId, string title, string body, Dictionary<string, string> data)
    {
        try
        {
            var user = await _userRepository.GetByIdAsync(userId);
            if (string.IsNullOrWhiteSpace(user?.FcmToken)) return;
            await _notificationService.SendMulticastAsync(new List<string> { user.FcmToken }, title, body, data);
        }
        catch
        {
            // Swallowed on purpose: the change is saved; the app also refreshes on next open.
        }
    }

    private async Task<string> PatientNameAsync(Guid patientId) =>
        (await _userRepository.GetByIdAsync(patientId))?.FullName ?? "Hasta";

    /// <summary>
    /// Silent NETWORK_UPDATED push to the patient and every care team member except <paramref name="actorId"/>
    /// (who already has the result). Best effort: never fails the team operation.
    /// </summary>
    private async Task NotifyNetworkUpdatedAsync(Guid patientId, string change, Guid? actorId)
    {
        try
        {
            var members = await _followerRepository.GetFollowersByPatientIdAsync(patientId);
            var tokens = members
                .Where(m => m.FollowerId != actorId)
                .Select(m => m.Follower?.FcmToken)
                .ToList();

            if (patientId != actorId)
                tokens.Add((await _userRepository.GetByIdAsync(patientId))?.FcmToken);

            var validTokens = tokens.Where(t => !string.IsNullOrWhiteSpace(t)).Select(t => t!).ToList();
            if (validTokens.Count == 0) return;

            await _notificationService.SendSilentAsync(validTokens, new Dictionary<string, string>
            {
                ["type"] = PushTypeNetworkUpdated,
                ["patientId"] = patientId.ToString(),
                ["change"] = change
            });
        }
        catch
        {
            // Swallowed on purpose: the change is saved; the app also refreshes on next open.
        }
    }

    public async Task<FollowerResponse> AddFollowerAsync(FollowerRequest request)
    {
        bool exists = await _followerRepository.RelationshipExistsAsync(request.PatientId, request.FollowerId);
        if (exists)
        {
            throw new Exception("This user is already following this patient.");
        }

        var relationship = new PatientFollower
        {
            PatientId = request.PatientId,
            FollowerId = request.FollowerId,
            Relationship = request.Relationship,
            IsPrimary = request.IsPrimary,
            CreatedAt = DateTime.UtcNow
        };

        var savedEntity = await _followerRepository.AddAsync(relationship);

        await NotifyNetworkUpdatedAsync(request.PatientId, "MEMBER_JOINED", actorId: null);

        return new FollowerResponse
        {
            Id = savedEntity.Id,
            PatientId = savedEntity.PatientId,
            FollowerId = savedEntity.FollowerId,
            Relationship = savedEntity.Relationship,
            IsPrimary = savedEntity.IsPrimary,
            CreatedAt = savedEntity.CreatedAt
        };
    }

    public async Task<InviteResponse> GenerateInviteAsync(GenerateInviteRequest request)
    {
        // Generate a clean, 6-character alphanumeric code (e.g., "A7X9WQ")
        string randomCode = Guid.NewGuid().ToString().Substring(0, 6).ToUpper();

        var invite = new PatientInvite
        {
            PatientId = request.PatientId,
            InviteCode = randomCode,
            IsPrimaryInvite = request.IsPrimaryInvite,
            ExpiresAt = DateTime.UtcNow.AddDays(7), // Link expires in 7 days for security
            IsActive = true
        };

        await _inviteRepository.AddAsync(invite);

        return new InviteResponse
        {
            InviteCode = invite.InviteCode,
            // Ekrem will configure the Flutter app to automatically open when a link like this is clicked on the phone
            DeepLinkUrl = $"alzheimerapp://invite?code={invite.InviteCode}",
            ExpiresAt = invite.ExpiresAt
        };
    }

    public async Task<FollowerResponse> AcceptInviteAsync(Guid newFollowerId, AcceptInviteRequest request)
    {
        // 1. Validate the code
        var invite = await _inviteRepository.GetByCodeAsync(request.InviteCode);

        if (invite == null) throw new Exception("Invalid or inactive invite code.");
        if (invite.ExpiresAt < DateTime.UtcNow) throw new Exception("This invite link has expired.");

        // 2. Check if they are already following this patient
        bool exists = await _followerRepository.RelationshipExistsAsync(invite.PatientId, newFollowerId);
        if (exists) throw new Exception("You are already linked to this patient.");

        // 3. Create the relationship using the role from the invite!
        //    A primary invite only makes the user primary if the patient still has no primary caregiver
        //    (two primary invites created before either was accepted must not produce two admins).
        bool becomesPrimary = invite.IsPrimaryInvite && !await _followerRepository.HasPrimaryFollowerAsync(invite.PatientId);
        var relationship = new PatientFollower
        {
            PatientId = invite.PatientId,
            FollowerId = newFollowerId,
            Relationship = request.Relationship,
            IsPrimary = becomesPrimary,
            CreatedAt = DateTime.UtcNow
        };

        var savedEntity = await _followerRepository.AddAsync(relationship);

        // 4. (Optional Security) If it was a Primary invite, burn the code so no one else can become Admin
        if (invite.IsPrimaryInvite)
        {
            invite.IsActive = false;
            await _inviteRepository.UpdateAsync(invite);
        }

        // 5. Let the primary caregiver know a new member joined (their team list can refresh).
        if (!relationship.IsPrimary)
        {
            var admins = await _followerRepository.GetFollowersByPatientIdAsync(invite.PatientId);
            var primary = admins.FirstOrDefault(a => a.IsPrimary);
            if (primary != null)
            {
                var memberName = (await _userRepository.GetByIdAsync(newFollowerId))?.FullName ?? "Yeni üye";
                var patientName = await PatientNameAsync(invite.PatientId);
                await TryNotifyUserAsync(primary.FollowerId,
                    "Bakım ekibine yeni üye katıldı",
                    $"{memberName}, {patientName} hastasının bakım ekibine katıldı.",
                    new Dictionary<string, string>
                    {
                        ["type"] = PushTypeCareTeamJoined,
                        ["patientId"] = invite.PatientId.ToString(),
                        ["patientName"] = patientName,
                        ["memberName"] = memberName
                    });
            }
        }

        await NotifyNetworkUpdatedAsync(invite.PatientId, "MEMBER_JOINED", actorId: newFollowerId);

        return new FollowerResponse
        {
            Id = savedEntity.Id,
            PatientId = savedEntity.PatientId,
            FollowerId = savedEntity.FollowerId,
            Relationship = savedEntity.Relationship,
            IsPrimary = savedEntity.IsPrimary,
            CreatedAt = savedEntity.CreatedAt
        };
    }
    public async Task TransferAdminRightsAsync(Guid patientId, Guid currentAdminId, Guid newAdminId)
    {
        // 1. Get both relationships
        var currentAdminRel = await _followerRepository.GetRelationshipAsync(patientId, currentAdminId);
        var newAdminRel = await _followerRepository.GetRelationshipAsync(patientId, newAdminId);

        if (currentAdminRel == null || newAdminRel == null)
            throw new Exception("One or both users are not linked to this patient.");

        // 2. Security Check: Ensure the person trying to transfer is actually the primary!
        if (!currentAdminRel.IsPrimary)
            throw new Exception("Only the current Primary Follower can transfer admin rights.");

        // 3. The Swap
        currentAdminRel.IsPrimary = false;
        newAdminRel.IsPrimary = true;

        // 4. Save to Database
        await _followerRepository.UpdateAsync(currentAdminRel);
        await _followerRepository.UpdateAsync(newAdminRel);

        // 5. Tell the new admin's phone, so its UI unlocks admin actions without polling.
        var patientName = await PatientNameAsync(patientId);
        await TryNotifyUserAsync(newAdminId,
            "👑 Bakım ekibi yöneticisi oldunuz",
            $"{patientName} için yönetici yetkisi size devredildi.",
            new Dictionary<string, string>
            {
                ["type"] = PushTypeRoleUpdated,
                ["patientId"] = patientId.ToString(),
                ["patientName"] = patientName,
                ["isPrimaryAdmin"] = "true"
            });
        await NotifyNetworkUpdatedAsync(patientId, "ADMIN_TRANSFERRED", actorId: currentAdminId);
    }
    public async Task<bool> CheckHasAdminAsync(Guid patientId)
    {
        return await _followerRepository.HasPrimaryFollowerAsync(patientId);
    }
    public async Task<FollowerDashboardResponse> GetDashboardDataAsync(Guid patientId, Guid followerId)
    {
        // Verify the follower actually has a security clearance to view this patient
        var relationship = await _followerRepository.GetRelationshipAsync(patientId, followerId);
        if (relationship == null)
        {
            throw new Exception("Access Denied. You are not authorized to view this patient's dashboard.");
        }

        var patient = await _userRepository.GetByIdAsync(patientId);
        if (patient == null) throw new Exception("Patient not found.");

        var lastLocation = await _locationRepository.GetLatestLocationAsync(patientId);

        // Safe zone status against the CURRENT zones: 0 = none defined, 1 = inside, 2 = outside.
        var activeZones = await _safeZoneRepository.GetActiveSafeZonesByPatientIdAsync(patientId);
        SafeZoneStatus? zoneStatus = activeZones.Count == 0 ? SafeZoneStatus.NoSafeZone
            : lastLocation == null ? null
            : SafeZoneGeometry.StatusOf(lastLocation.Latitude, lastLocation.Longitude, activeZones, lastLocation.AccuracyMeters);

        var alerts = await _alertRepository.GetPatientAlertsAsync(patientId, visibleToUserId: followerId); // newest first, without ones this user deleted
        var readIds = await _alertRepository.GetReadAlertIdsAsync(patientId, followerId); // read state is per user
        var unreadCount = alerts.Count(a => !readIds.Contains(a.Id));
        var latestAlert = alerts.FirstOrDefault();
        var todayLogs = await _medicineLogService.GetDailyLogsAsync(patientId, DateTime.UtcNow);

        return new FollowerDashboardResponse
        {
            PatientId = patient.Id,
            PatientName = patient.FullName,
            ProfilePhotoUrl = patient.ProfilePhotoUrl,

            // Pass the specific permissions flag back down
            CurrentUserIsAdmin = relationship.IsPrimary,
            Permissions = PatientPermissions.ForFollower(relationship.IsPrimary),
            LastLatitude = lastLocation?.Latitude,
            LastLongitude = lastLocation?.Longitude,
            ZoneStatus = zoneStatus,
            LastSeenAt = lastLocation?.RecordedAt,
            BatteryLevel = lastLocation?.BatteryLevel,
            IsCharging = lastLocation?.IsCharging,
            UnreadAlertCount = unreadCount,
            LatestAlert = latestAlert != null ? new AlertResponse
            {
                Id = latestAlert.Id,
                PatientId = latestAlert.PatientId,
                AlertType = latestAlert.AlertType,
                Message = latestAlert.Message,
                SentAt = latestAlert.SentAt,
                IsRead = readIds.Contains(latestAlert.Id)
            } : null,
            TotalMedsToday = todayLogs.Count,
            MedsTakenToday = todayLogs.Count(l => l.Status == MedicineStatus.Taken),
            // Not taken yet: still to come (Pending) or time passed but still takeable (Overdue).
            UpcomingMeds = todayLogs.Where(l => l.Status is MedicineStatus.Pending or MedicineStatus.Overdue).ToList()
        };
    }

    // Paste these new/updated methods right into your existing service class:

    public async Task<InviteResponse> GenerateInviteAsync(Guid requesterId, GenerateInviteRequest request, bool isSystemAdmin = false)
    {
        bool hasAdmin = await _followerRepository.HasPrimaryFollowerAsync(request.PatientId);

        // 🚨 Without an admin yet, only the patient themself (their QR screen) or a system admin may create the
        //    "genesis" primary invite. Otherwise anyone could make themselves admin of any patient.
        if (!hasAdmin && requesterId != request.PatientId && !isSystemAdmin)
        {
            throw new UnauthorizedAccessException("Only the patient can create the first (primary) caregiver invite.");
        }

        if (hasAdmin)
        {
            // 🚨 SECURITY VALIDATION: If the group has an admin, only THAT admin can generate new invites!
            var currentRelationship = await _followerRepository.GetRelationshipAsync(request.PatientId, requesterId);
            if (currentRelationship == null || !currentRelationship.IsPrimary)
            {
                throw new Exception("Unauthorized. Only the Primary Caregiver can invite other family members.");
            }

            // Force the invite type to be standard secondary if an admin already occupies the slot
            request.IsPrimaryInvite = false;
        }
        else
        {
            // If there is no admin yet, this is the master genesis invite
            request.IsPrimaryInvite = true;
        }

        // Generate a clean, 6-character alphanumeric code
        string randomCode = Guid.NewGuid().ToString().Substring(0, 6).ToUpper();

        var invite = new PatientInvite
        {
            PatientId = request.PatientId,
            InviteCode = randomCode,
            IsPrimaryInvite = request.IsPrimaryInvite,
            ExpiresAt = DateTime.UtcNow.AddDays(2), // Reduced to 2 days for tight medical security
            IsActive = true
        };

        await _inviteRepository.AddAsync(invite);

        return new InviteResponse
        {
            InviteCode = invite.InviteCode,
            DeepLinkUrl = $"alzheimerapp://invite?code={invite.InviteCode}",
            ExpiresAt = invite.ExpiresAt
        };
    }

    public async Task<List<CareTeamMemberResponse>> GetCareTeamAsync(Guid patientId)
{
    var relationships = await _followerRepository.GetFollowersByPatientIdAsync(patientId);
    
    return relationships.Select(r => new CareTeamMemberResponse
    {
        FollowerId = r.FollowerId,
        FullName = r.Follower?.FullName ?? "Unknown Member",
        Phone = r.Follower?.Phone ?? "No Phone Linked",
        ProfilePhotoUrl = r.Follower?.ProfilePhotoUrl,
        RelationshipType = r.Relationship,
        IsPrimary = r.IsPrimary,
        JoinedAt = r.CreatedAt
    }).ToList();
}

public async Task RemoveFollowerAsync(Guid patientId, Guid adminId, Guid followerId)
{
    // 1. Verify the person eviction-testing is the group administrator
    var adminRel = await _followerRepository.GetRelationshipAsync(patientId, adminId);
    if (adminRel == null || !adminRel.IsPrimary)
    {
        throw new Exception("Action denied. Only the Primary Caregiver can manage team membership.");
    }

    if (adminId == followerId)
    {
        throw new Exception("You cannot remove yourself as Primary Admin. Transfer ownership first.");
    }

    // 2. Fetch target relation and execute eviction
    var targetRel = await _followerRepository.GetRelationshipAsync(patientId, followerId);
    if (targetRel == null)
    {
        throw new Exception("The specified member is not linked to this patient's care team.");
    }

    await _followerRepository.RemoveAsync(targetRel);

        var patientName = await PatientNameAsync(patientId);
        await TryNotifyUserAsync(followerId,
            "Bakım ekibinden çıkarıldınız",
            $"Artık {patientName} hastasının bakım ekibinde değilsiniz.",
            new Dictionary<string, string>
            {
                ["type"] = PushTypeCareTeamRemoved,
                ["patientId"] = patientId.ToString(),
                ["patientName"] = patientName
            });
        await NotifyNetworkUpdatedAsync(patientId, "MEMBER_REMOVED", actorId: adminId);
    }
    public async Task LeavePatientAsync(Guid patientId, Guid followerId)
    {
        // Find the relationship record
        var relationship = await _followerRepository.GetRelationshipAsync(patientId, followerId);
        if (relationship == null)
        {
            throw new Exception("You are not linked to this patient.");
        }

        // If they are the primary admin, block them from leaving blindly!
        if (relationship.IsPrimary)
        {
            throw new Exception("Action Denied: As the Primary Caregiver, you cannot leave the care team until you transfer Admin rights to another family member.");
        }

        // If they are a standard follower, let them leave cleanly
        await _followerRepository.RemoveAsync(relationship);
        await NotifyNetworkUpdatedAsync(patientId, "MEMBER_LEFT", actorId: followerId);
    }


    public async Task<CareTeamMemberResponse> UpdateRelationshipAsync(Guid patientId, Guid followerId, string? relationship, Guid requesterId)
    {
        var value = relationship?.Trim() ?? string.Empty;
        if (value.Length == 0) throw new ArgumentException("Relationship is required.");
        if (value.Length > MaxRelationshipLength)
            throw new ArgumentException($"Relationship can be at most {MaxRelationshipLength} characters.");

        var member = await _followerRepository.GetRelationshipAsync(patientId, followerId)
            ?? throw new KeyNotFoundException("The specified member is not linked to this patient's care team.");

        if (member.Relationship != value)
        {
            member.Relationship = value;
            await _followerRepository.UpdateAsync(member);
            await NotifyNetworkUpdatedAsync(patientId, "RELATIONSHIP_UPDATED", actorId: requesterId);
        }

        var user = await _userRepository.GetByIdAsync(followerId);
        return new CareTeamMemberResponse
        {
            FollowerId = member.FollowerId,
            FullName = user?.FullName ?? "Unknown Member",
            Phone = user?.Phone ?? "No Phone Linked",
            ProfilePhotoUrl = user?.ProfilePhotoUrl,
            RelationshipType = member.Relationship,
            IsPrimary = member.IsPrimary,
            JoinedAt = member.CreatedAt
        };
    }

    public async Task<List<TrackedPatientResponse>> GetTrackedPatientsAsync(Guid followerId)
    {
        var links = await _followerRepository.GetRelationshipsByFollowerIdAsync(followerId);

        return links.Select(l => new TrackedPatientResponse
        {
            PatientId = l.PatientId,
            FullName = l.Patient?.FullName ?? "Unknown Patient",
            ProfilePhotoUrl = l.Patient?.ProfilePhotoUrl,
            IsPrimaryAdmin = l.IsPrimary,
            Permissions = PatientPermissions.ForFollower(l.IsPrimary),
            JoinedAt = l.CreatedAt
        }).ToList();
    }
}