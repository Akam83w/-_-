#include "StreetFootballGameMode.h"
#include "StreetFootballCharacter.h"
#include "StreetBall.h"
#include "Engine/World.h"

AStreetFootballGameMode::AStreetFootballGameMode()
{
    DefaultPawnClass = AStreetFootballCharacter::StaticClass();
    FootballerClass = AStreetFootballCharacter::StaticClass();
    BallClass = AStreetBall::StaticClass();
}
void AStreetFootballGameMode::BeginPlay()
{
    Super::BeginPlay();
    SpawnStreetMatch();
}
void AStreetFootballGameMode::SpawnStreetMatch()
{
    if (!GetWorld() || !FootballerClass) return;
    const FVector Formation[5] = { FVector(-CourtHalfLength * .82f,0,0), FVector(-CourtHalfLength * .48f,-CourtHalfWidth * .48f,0), FVector(-CourtHalfLength * .48f,CourtHalfWidth * .48f,0), FVector(-CourtHalfLength * .16f,-CourtHalfWidth * .25f,0), FVector(-CourtHalfLength * .16f,CourtHalfWidth * .25f,0) };
    for (int32 Team=0; Team<2; ++Team)
    {
        for (int32 Slot=0; Slot<PlayersPerTeam; ++Slot)
        {
            FVector P = Formation[Slot];
            if (Team == 1) P.X *= -1.f;
            FActorSpawnParameters Params;
            Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn;
            AStreetFootballCharacter* Player = GetWorld()->SpawnActor<AStreetFootballCharacter>(FootballerClass, P + FVector(0,0,96), FRotator(0, Team == 0 ? 0.f : 180.f, 0.f), Params);
            if (Player) Player->Tags.Add(Team == 0 ? FName("Falcons") : FName("Wolves"));
        }
    }
    if (BallClass)
    {
        FActorSpawnParameters Params;
        Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
        GetWorld()->SpawnActor<AActor>(BallClass, FVector(0,0,110), FRotator::ZeroRotator, Params);
    }
}
