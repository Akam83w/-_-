#include "StreetFootballAIController.h"
#include "StreetFootballCharacter.h"
#include "StreetFootballMatchManager.h"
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
    SetControlRotation(FRotator::ZeroRotator);
    AStreetFootballMatchManager* Manager=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass()));
    AStreetBall* Ball=Cast<AStreetBall>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetBall::StaticClass()));
    if (!Ball || !Manager) return;
    const bool bHome=Self->Tags.Contains(FName("Falcons"));
    if (Self->bIsKeeper && Manager->BallOwner!=Self)
    {
        const float OwnGoalX=bHome?-1880.f:1880.f;
        const FVector KeeperTarget(OwnGoalX,FMath::Clamp(Ball->GetActorLocation().Y,-210.f,210.f),96.f);
        const FVector KeeperMove=(KeeperTarget-Self->GetActorLocation()).GetSafeNormal2D();
        Self->SetMoveInput(FVector(KeeperMove.X,KeeperMove.Y,0.f));
        Self->SetSprinting(FVector::Dist2D(Self->GetActorLocation(),Ball->GetActorLocation())<700.f);
        return;
    }
    if (Manager->BallOwner==Self)
    {
        const FVector Goal(bHome?2000.f:-2000.f,0.f,Self->GetActorLocation().Z);
        const float GoalDistance=FVector::Dist2D(Self->GetActorLocation(),Goal);
        AStreetFootballCharacter* NearestOpponent=nullptr; float OpponentDistance=FLT_MAX;
        for (TActorIterator<AStreetFootballCharacter> It(GetWorld());It;++It)
        {
            AStreetFootballCharacter* Other=*It;
            if (!Other || Other==Self || Other->Tags.Contains(bHome?FName("Falcons"):FName("Wolves"))) continue;
            const float D=FVector::Dist2D(Self->GetActorLocation(),Other->GetActorLocation());
            if (D<OpponentDistance) { OpponentDistance=D; NearestOpponent=Other; }
        }
        const FVector Drive=(Goal-Self->GetActorLocation()).GetSafeNormal2D();
        Self->SetMoveInput(Drive); Self->SetSprinting(OpponentDistance>350.f);
        if (GoalDistance<1250.f && (OpponentDistance>180.f || FMath::FRand()<.35f)) Manager->ShootBall(Self,FMath::FRandRange(.45f,.9f),FMath::FRandRange(-1.f,1.f));
        else if (OpponentDistance<260.f && FMath::FRand()<.28f) Manager->PerformSkill(Self,FName("elastico"));
        else if (OpponentDistance<220.f && FMath::FRand()<.4f) Manager->PassBall(Self);
        return;
    }
    AStreetFootballCharacter* ClosestTeammate=nullptr; float Closest=FLT_MAX;
    for (TActorIterator<AStreetFootballCharacter> It(GetWorld());It;++It)
    {
        AStreetFootballCharacter* Other=*It;
        if (!Other || Other==Self || Other->Tags.Contains(bHome?FName("Wolves"):FName("Falcons"))) continue;
        const float D=FVector::DistSquared2D(Other->GetActorLocation(),Ball->GetActorLocation());
        if (D<Closest) { Closest=D; ClosestTeammate=Other; }
    }
    const FVector ToBall=Ball->GetActorLocation()-Self->GetActorLocation();
    const bool bPressBall=!ClosestTeammate || FVector::DistSquared2D(Self->GetActorLocation(),Ball->GetActorLocation())<=Closest;
    FVector Target=Ball->GetActorLocation();
    if (!bPressBall && ClosestTeammate)
    {
        const float Side=Self->GetActorLocation().Y>=0.f?1.f:-1.f;
        Target=Ball->GetActorLocation()+FVector(bHome?-260.f:260.f,Side*SupportSpacing,0.f);
    }
    const FVector Direction=(Target-Self->GetActorLocation()).GetSafeNormal2D();
    Self->SetMoveInput(FVector(Direction.X,Direction.Y,0.f));
    Self->SetSprinting(ToBall.SizeSquared2D()>950.f*950.f);
}
