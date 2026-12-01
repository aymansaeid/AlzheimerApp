using AlzheimerApp.Application.Interfaces.Repositories;
using AlzheimerApp.Domain.Entities;
using AlzheimerApp.Domain.Enums;
using AlzheimerApp.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace AlzheimerApp.Infrastructure.Repositories;

public class AlertHistoryRepository : IAlertHistoryRepository
{
    private readonly ApplicationDbContext _context;

    public AlertHistoryRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task AddAsync(AlertHistory alert)
    {
        await _context.AlertHistories.AddAsync(alert);
        await _context.SaveChangesAsync();
    }

    public async Task<AlertHistory?> GetByIdAsync(Guid id)
    {
        return await _context.AlertHistories.FindAsync(id);
    }

    public async Task<List<AlertHistory>> GetPatientAlertsAsync(Guid patientId, Guid? visibleToUserId = null)
    {
        var query = _context.AlertHistories
            .AsNoTracking()
            .Where(a => a.PatientId == patientId);

        if (visibleToUserId.HasValue)
        {
            var userId = visibleToUserId.Value;
            query = query.Where(a => !a.Reads.Any(r => r.UserId == userId && r.DeletedAt != null));
        }

        return await query
            .OrderByDescending(a => a.SentAt) // Newest alerts first!
            .ToListAsync();
    }

    public async Task UpdateAsync(AlertHistory alert)
    {
        _context.AlertHistories.Update(alert);
        await _context.SaveChangesAsync();
    }

    public async Task<AlertHistory?> GetLatestByTypeAsync(Guid patientId, AlertType alertType)
    {
        return await _context.AlertHistories
            .AsNoTracking()
            .Where(a => a.PatientId == patientId && a.AlertType == alertType)
            .OrderByDescending(a => a.SentAt)
            .FirstOrDefaultAsync();
    }

    public async Task<HashSet<Guid>> GetReadAlertIdsAsync(Guid patientId, Guid userId)
    {
        var ids = await _context.AlertReads
            .Where(r => r.UserId == userId && r.Alert!.PatientId == patientId)
            .Select(r => r.AlertId)
            .ToListAsync();
        return ids.ToHashSet();
    }

    public async Task<int> CountUnreadAsync(Guid patientId, Guid userId)
    {
        return await _context.AlertHistories
            .CountAsync(a => a.PatientId == patientId && !a.Reads.Any(r => r.UserId == userId));
    }

    public async Task MarkAsReadAsync(Guid alertId, Guid userId)
    {
        // ON CONFLICT: tapping twice (or two devices of the same user) never fails.
        await _context.Database.ExecuteSqlInterpolatedAsync($@"
            INSERT INTO ""AlertReads"" (""AlertId"", ""UserId"", ""ReadAt"")
            VALUES ({alertId}, {userId}, {DateTime.UtcNow})
            ON CONFLICT DO NOTHING");
    }

    public async Task<int> MarkAllAsReadAsync(Guid patientId, Guid userId)
    {
        return await _context.Database.ExecuteSqlInterpolatedAsync($@"
            INSERT INTO ""AlertReads"" (""AlertId"", ""UserId"", ""ReadAt"")
            SELECT a.""Id"", {userId}, {DateTime.UtcNow}
            FROM ""AlertHistories"" a
            WHERE a.""PatientId"" = {patientId}
            ON CONFLICT DO NOTHING");
    }

    public async Task DeleteForUserAsync(Guid alertId, Guid userId)
    {
        var now = DateTime.UtcNow;
        await _context.Database.ExecuteSqlInterpolatedAsync($@"
            INSERT INTO ""AlertReads"" (""AlertId"", ""UserId"", ""ReadAt"", ""DeletedAt"")
            VALUES ({alertId}, {userId}, {now}, {now})
            ON CONFLICT (""AlertId"", ""UserId"") DO UPDATE SET ""DeletedAt"" = EXCLUDED.""DeletedAt""
            WHERE ""AlertReads"".""DeletedAt"" IS NULL");
    }

    public async Task<int> DeleteAllForUserAsync(Guid patientId, Guid userId)
    {
        var now = DateTime.UtcNow;
        return await _context.Database.ExecuteSqlInterpolatedAsync($@"
            INSERT INTO ""AlertReads"" (""AlertId"", ""UserId"", ""ReadAt"", ""DeletedAt"")
            SELECT a.""Id"", {userId}, {now}, {now}
            FROM ""AlertHistories"" a
            WHERE a.""PatientId"" = {patientId}
            ON CONFLICT (""AlertId"", ""UserId"") DO UPDATE SET ""DeletedAt"" = EXCLUDED.""DeletedAt""
            WHERE ""AlertReads"".""DeletedAt"" IS NULL");
    }

}