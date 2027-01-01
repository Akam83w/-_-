#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "StreetPitch.h"
#include "StreetFootballGameMode.generated.h"

USTRUCT(BlueprintType)
struct FStreetRosterEntry
{
    GENERATED_BODY()
    UPROPERTY(EditAnywhere, BlueprintReadWrite) FText Name;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) FText Nickname;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 Speed = 75;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 Dribble = 70;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 Shot = 70;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 Defence = 65;
    UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 Keeper = 20;
};
UCLASS()
class STREETFOOTBALL_API AStreetFootballGameMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    AStreetFootballGameMode();
    virtual void BeginPlay() override;
    UPROPERTY(EditDefaultsOnly, Category="Match") TSubclassOf<class AStreetFootballCharacter> FootballerClass;
    UPROPERTY(EditDefaultsOnly, Category="Match") TSubclassOf<class AActor> BallClass;
    UPROPERTY(EditDefaultsOnly, Category="Match") TSubclassOf<class AStreetPitch> PitchClass;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") TArray<int32> HomeRosterIds = {0,1,2,3,4};
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") TArray<FStreetRosterEntry> Roster;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") int32 PlayersPerTeam = 5;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float MatchDuration = 180.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") int32 GoalLimit = 7;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") EStreetVenue Venue = EStreetVenue::RigaArena;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float CourtHalfLength = 2000.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float CourtHalfWidth = 1300.f;
    UFUNCTION(BlueprintCallable, Category="Match") void SpawnStreetMatch();
};
