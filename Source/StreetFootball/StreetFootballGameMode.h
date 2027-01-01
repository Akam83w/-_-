#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "StreetPitch.h"
#include "StreetFootballGameMode.generated.h"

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
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") int32 PlayersPerTeam = 5;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float MatchDuration = 180.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") int32 GoalLimit = 7;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") EStreetVenue Venue = EStreetVenue::IronYard;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float CourtHalfLength = 2000.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Match") float CourtHalfWidth = 1300.f;
    UFUNCTION(BlueprintCallable, Category="Match") void SpawnStreetMatch();
};
