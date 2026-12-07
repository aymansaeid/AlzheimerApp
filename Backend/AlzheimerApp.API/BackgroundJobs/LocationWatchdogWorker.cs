using AlzheimerApp.Application.Interfaces.Services;

namespace AlzheimerApp.API.BackgroundJobs;

/// <summary>
/// Every 5 minutes: tells the care team when a patient has sent no location for an hour
/// ("📵 Konum alınamıyor", FCM type LOCATION_LOST), once per silence.
/// </summary>
public class LocationWatchdogWorker : BackgroundService
{
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly WorkerHeartbeat _heartbeat;
    private readonly ILogger<LocationWatchdogWorker> _logger;

    public LocationWatchdogWorker(IServiceScopeFactory scopeFactory, WorkerHeartbeat heartbeat, ILogger<LocationWatchdogWorker> logger)
    {
        _scopeFactory = scopeFactory;
        _heartbeat = heartbeat;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("Location watchdog started.");

        using var timer = new PeriodicTimer(TimeSpan.FromMinutes(5));
        do
        {
            try
            {
                using var scope = _scopeFactory.CreateScope();
                var locationService = scope.ServiceProvider.GetRequiredService<ILocationService>();

                int notified = await locationService.NotifyLostLocationsAsync(stoppingToken);
                _heartbeat.Success(nameof(LocationWatchdogWorker), notified);
                if (notified > 0) _logger.LogInformation("Sent {Count} 'location lost' alerts.", notified);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                _heartbeat.Failure(nameof(LocationWatchdogWorker), ex);
                _logger.LogError(ex, "Location watchdog failed.");
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}