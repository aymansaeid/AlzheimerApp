namespace AlzheimerApp.Domain.Enums;

public enum UserRole
{
    Patient,
    Follower,
    Admin
}

public enum AlertType
{
    SafeZoneBreach,
    AnomalyDetected,
    MedicineMissed,
    Emergency,
    MedicineReminder,
    /// <summary>5 – no location received from the patient for a long time (phone off, no internet, app closed).</summary>
    LocationLost
}

public enum MemoryContentType
{
    Photo,
    Voice,
    IdentityCard
}

public enum MedicineStatus
{
    /// <summary>0 – its time has not come yet.</summary>
    Pending,
    /// <summary>1 – taken.</summary>
    Taken,
    /// <summary>2 – not taken within an hour of its time (set automatically).</summary>
    Missed,
    /// <summary>
    /// 3 – its time has passed but it is not marked yet (and not missed yet). NEVER stored: the API returns it
    /// instead of Pending for doses whose time has passed. The dose can still be marked as taken.
    /// </summary>
    Overdue
}

/// <summary>Where the patient is relative to their safe zones.</summary>
public enum SafeZoneStatus
{
    /// <summary>0 – the patient has no active safe zone.</summary>
    NoSafeZone,
    /// <summary>1 – inside at least one active safe zone.</summary>
    Inside,
    /// <summary>2 – outside every active safe zone.</summary>
    Outside
}