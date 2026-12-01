namespace AlzheimerApp.Domain.Entities;

/// <summary>
/// "User X has read alert Y". Read state is per user: one caregiver reading an alert
/// does not mark it read for the rest of the care team.
/// </summary>
public class AlertRead
{
    public Guid AlertId { get; set; }
    public AlertHistory? Alert { get; set; }

    public Guid UserId { get; set; }
    public User? User { get; set; }

    public DateTime ReadAt { get; set; } = DateTime.UtcNow;

    public DateTime? DeletedAt { get; set; }
}