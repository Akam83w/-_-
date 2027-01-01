#include "StreetFootballGameMode.h"
#include "StreetFootballCharacter.h"
#include "StreetFootballAIController.h"
#include "StreetBall.h"
#include "StreetPitch.h"
#include "GameFramework/PlayerController.h"
#include "Engine/World.h"

AStreetFootballGameMode::AStreetFootballGameMode()
{
    DefaultPawnClass = nullptr;
    FootballerClass = AStreetFootballCharacter::StaticClass();
    BallClass = AStreetBall::StaticClass();
    PitchClass = AStreetPitch::StaticClass();
}
void AStreetFootballGameMode::BeginPlay()
{
    Super::BeginPlay();
    SpawnStreetMatch();
}
void AStreetFootballGameMode::SpawnStreetMatch()
{
    if (!GetWorld() || !FootballerClass) return;
    if (PitchClass)
    {
        AStreetPitch* Pitch = GetWorld()->SpawnActor<AStreetPitch>(PitchClass, FVector::ZeroVector, FRotator::ZeroRotator);
        if (Pitch) { Pitch->Venue = Venue; Pitch->HalfLength = CourtHalfLength; Pitch->HalfWidth = CourtHalfWidth; Pitch->BuildVenue(); }
    }
    const FVector Formation[5] = {
        FVector(-CourtHalfLength * .82f,0,0), FVector(-CourtHalfLength * .48f,-CourtHalfWidth * .48f,0),
        FVector(-CourtHalfLength * .48f,CourtHalfWidth * .48f,0), FVector(-CourtHalfLength * .16f,-CourtHalfWidth * .25f,0),
        FVector(-CourtHalfLength * .16f,CourtHalfWidth * .25f,0)
    };
    APlayerController* Human = GetWorld()->GetFirstPlayerController();
    for (int32 Team=0; Team<2; ++Team)
    {
        for (int32 Slot=0; Slot<PlayersPerTeam && Slot<5; ++Slot)
        {
            FVector P = Formation[Slot];
            if (Team == 1) P.X *= -1.f;
            FActorSpawnParameters Params;
            Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn;
            AStreetFootballCharacter* Player = GetWorld()->SpawnActor<AStreetFootballCharacter>(FootballerClass, P + FVector(0,0,96), FRotator(0, Team == 0 ? 0.f : 180.f, 0.f), Params);
            if (!Player) continue;
            Player->Tags.Add(Team == 0 ? FName("Falcons") : FName("Wolves"));
            if (Team == 0 && Slot == 0 && Human) Human->Possess(Player);
            else
            {
                AStreetFootballAIController* AI = GetWorld()->SpawnActor<AStreetFootballAIController>();
                if (AI) AI->Possess(Player);
            }
        }
    }
    if (BallClass)
    {
        FActorSpawnParameters Params;
        Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
        GetWorld()->SpawnActor<AActor>(BallClass, FVector(0,0,110), FRotator::ZeroRotator, Params);
    }
}
