namespace AlzheimerApp.Application.DTOs.Followers;

/// <summary>Body of <c>PUT /api/Follower/patient/{patientId}/members/{followerId}/relationship</c>.</summary>
public class UpdateRelationshipRequest
{
    /// <summary>How the member is related to the patient, e.g. "Oğlu", "Kızı", "Eşi" (max 50 characters).</summary>
    public string Relationship { get; set; } = string.Empty;
}