#include "StreetFootballAIController.h"
#include "StreetFootballCharacter.h"
#include "StreetBall.h"
#include "Kismet/GameplayStatics.h"
#include "EngineUtils.h"

AStreetFootballAIController::AStreetFootballAIController() { PrimaryActorTick.bCanEverTick = true; }
void AStreetFootballAIController::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    ThinkClock += DeltaSeconds;
    if (ThinkClock >= ThinkInterval) { ThinkClock = 0.f; ThinkStreetTactics(); }
}
void AStreetFootballAIController::ThinkStreetTactics()
{
    AStreetFootballCharacter* Self = Cast<AStreetFootballCharacter>(GetPawn());
    if (!Self || !GetWorld()) return;
    AStreetBall* Ball = Cast<AStreetBall>(UGameplayStatics::GetActorOfClass(GetWorld(), AStreetBall::StaticClass()));
    if (!Ball) return;
    const bool bHome = Self->Tags.Contains(FName("Falcons"));
    AStreetFootballCharacter* ClosestTeammate = nullptr;
    float Closest = TNumericLimits<float>::Max();
    for (TActorIterator<AStreetFootballCharacter> It(GetWorld()); It; ++It)
    {
        AStreetFootballCharacter* Other = *It;
        if (Other == Self || Other->Tags.Contains(bHome ? FName("Wolves") : FName("Falcons"))) continue;
        const float D = FVector::DistSquared2D(Other->GetActorLocation(), Ball->GetActorLocation());
        if (D < Closest) { Closest = D; ClosestTeammate = Other; }
    }
    const FVector ToBall = Ball->GetActorLocation() - Self->GetActorLocation();
    const bool bPressBall = !ClosestTeammate || FVector::DistSquared2D(Self->GetActorLocation(), Ball->GetActorLocation()) <= Closest;
    FVector Target = Ball->GetActorLocation();
    if (!bPressBall && ClosestTeammate)
    {
        const float Side = (Self->GetActorLocation().Y >= 0.f) ? 1.f : -1.f;
        Target = Ball->GetActorLocation() + FVector(bHome ? -260.f : 260.f, Side * SupportSpacing, 0.f);
    }
    const FVector Direction = (Target - Self->GetActorLocation()).GetSafeNormal2D();
    Self->SetMoveInput(FVector(Direction.X, Direction.Y, 0.f));
    Self->SetSprinting(ToBall.SizeSquared2D() > 950.f * 950.f);
}
