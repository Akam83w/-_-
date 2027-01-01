#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "StreetFootballMatchManager.generated.h"

UENUM(BlueprintType)
enum class EStreetPassType : uint8
{
    Ground UMETA(DisplayName="Ground Pass"),
    Lofted UMETA(DisplayName="Lofted Pass"),
    Through UMETA(DisplayName="Through Ball")
};

UCLASS()
class STREETFOOTBALL_API AStreetFootballMatchManager : public AActor
{
    GENERATED_BODY()
public:
    AStreetFootballMatchManager();
    virtual void Tick(float DeltaSeconds) override;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float SurgeThreshold = 100.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float MatchSeconds = 180.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float CourtHalfLength = 2000.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float GoalHalfWidth = 240.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") int32 GoalLimit = 7;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Passing", meta=(ClampMin="0.0", ClampMax="1.0")) float PassLeadStrength = 0.72f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Passing", meta=(ClampMin="0.0", ClampMax="1.0")) float LaneBlockPenalty = 0.85f;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") bool bGoldenGoal = false;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") bool bMatchOver = false;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") float TimeRemaining = 180.f;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") int32 FalconsScore = 0;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") int32 WolvesScore = 0;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") float FalconsSurge = 0.f;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") float WolvesSurge = 0.f;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Match") TObjectPtr<class AStreetFootballCharacter> BallOwner;
    UFUNCTION(BlueprintCallable, Category="Match|Passing") void PassBall(AStreetFootballCharacter* Player, EStreetPassType PassType = EStreetPassType::Ground);
    UFUNCTION(BlueprintCallable, Category="Match") void SwitchControlledPlayer(class APlayerController* Controller);
    UFUNCTION(BlueprintCallable, Category="Match") void ShootBall(AStreetFootballCharacter* Player, float Charge, float SideAim = 0.f);
    UFUNCTION(BlueprintCallable, Category="Match") void PerformSkill(AStreetFootballCharacter* Player, FName SkillName);
    UFUNCTION(BlueprintCallable, Category="Match") void AttemptTackle(AStreetFootballCharacter* Player, bool bSlide);
    UFUNCTION(BlueprintCallable, Category="Match") void AddSurgePoints(int32 Team, float Points);
    UFUNCTION(BlueprintCallable, Category="Match") void ActivateGamebreaker(AStreetFootballCharacter* Player);
protected:
    virtual void BeginPlay() override;
private:
    UPROPERTY() TObjectPtr<class AStreetBall> Ball;
    float SkillCooldown = 0.f;
    float TouchClock = 0.f;
    FName LastSkill[2] = { NAME_None, NAME_None };
    int32 TeamOf(const AStreetFootballCharacter* Player) const;
    TArray<AStreetFootballCharacter*> GetPlayers() const;
    AStreetFootballCharacter* BestPassTarget(AStreetFootballCharacter* Player, EStreetPassType PassType) const;
    void UpdatePossession(float DeltaSeconds);
};
