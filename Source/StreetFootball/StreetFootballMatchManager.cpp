#include "StreetFootballMatchManager.h"
#include "StreetFootballCharacter.h"
#include "StreetBall.h"
#include "EngineUtils.h"
#include "Kismet/GameplayStatics.h"
#include "Components/SphereComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Engine/World.h"
#include "TimerManager.h"

AStreetFootballMatchManager::AStreetFootballMatchManager()
{
    PrimaryActorTick.bCanEverTick = true;
}
void AStreetFootballMatchManager::BeginPlay()
{
    Super::BeginPlay();
    TimeRemaining = MatchSeconds;
    Ball = Cast<AStreetBall>(UGameplayStatics::GetActorOfClass(GetWorld(), AStreetBall::StaticClass()));
}
int32 AStreetFootballMatchManager::TeamOf(const AStreetFootballCharacter* Player) const
{
    return Player && Player->Tags.Contains(FName("Wolves")) ? 1 : 0;
}
TArray<AStreetFootballCharacter*> AStreetFootballMatchManager::GetPlayers() const
{
    TArray<AStreetFootballCharacter*> Result;
    if (GetWorld()) for (TActorIterator<AStreetFootballCharacter> It(GetWorld()); It; ++It) Result.Add(*It);
    return Result;
}
void AStreetFootballMatchManager::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (TimeRemaining > 0.f && !bMatchOver)
    {
        TimeRemaining = FMath::Max(0.f, TimeRemaining - DeltaSeconds);
        if (TimeRemaining <= 0.f) { if (FalconsScore == WolvesScore) bGoldenGoal = true; else bMatchOver = true; }
    }
    SkillCooldown = FMath::Max(0.f, SkillCooldown - DeltaSeconds);
    if (!Ball) Ball = Cast<AStreetBall>(UGameplayStatics::GetActorOfClass(GetWorld(), AStreetBall::StaticClass()));
    if (Ball && !bMatchOver)
    {
        const FVector BP=Ball->GetActorLocation();
        if (FMath::Abs(BP.Y)<GoalHalfWidth && BP.Z<260.f && FMath::Abs(BP.X)>CourtHalfLength)
        {
            if (BP.X>0.f) { ++FalconsScore; AddSurgePoints(0,5.f); } else { ++WolvesScore; AddSurgePoints(1,5.f); }
            BallOwner=nullptr; Ball->ResetBall(FVector(0,0,110));
            if ((GoalLimit>0 && (FalconsScore>=GoalLimit || WolvesScore>=GoalLimit)) || (bGoldenGoal && FalconsScore!=WolvesScore)) bMatchOver=true;
            else { for (AStreetFootballCharacter* P : GetPlayers()) { P->SetActorLocation(P->MatchStartLocation); if (P->GetCharacterMovement()) P->GetCharacterMovement()->StopMovementImmediately(); } }
        }
        else UpdatePossession(DeltaSeconds);
    }
}
void AStreetFootballMatchManager::UpdatePossession(float DeltaSeconds)
{
    if (BallOwner && IsValid(BallOwner))
    {
        TouchClock += DeltaSeconds * (3.f + BallOwner->GetVelocity().Size2D() * .0125f);
        const float Touch = FMath::Abs(FMath::Sin(TouchClock)) * FMath::Clamp(BallOwner->GetVelocity().Size2D()/900.f,0.f,1.f);
        const float Loose = .5f + (1.f-BallOwner->DribbleSkill)*.6f + (BallOwner->bSprinting?.35f:0.f);
        const FVector Target = BallOwner->GetActorLocation() + BallOwner->GetActorForwardVector()*(48.f+Touch*Loose*100.f) + FVector(0,0,12.f);
        Ball->SetActorLocation(FMath::VInterpTo(Ball->GetActorLocation(),Target,DeltaSeconds,17.f));
        Ball->SetHeld(true);
        return;
    }
    BallOwner = nullptr;
    float BestDistance = 78.f;
    AStreetFootballCharacter* Best = nullptr;
    for (AStreetFootballCharacter* P : GetPlayers())
    {
        if (!P || P->GetVelocity().Z > 250.f) continue;
        const float D = FVector::Dist2D(P->GetActorLocation(),Ball->GetActorLocation());
        if (D < BestDistance && Ball->GetActorLocation().Z < P->GetActorLocation().Z + (P->bIsKeeper?200.f:90.f)) { BestDistance=D; Best=P; }
    }
    if (Best) { BallOwner=Best; Ball->SetHeld(true); }
}
AStreetFootballCharacter* AStreetFootballMatchManager::BestPassTarget(AStreetFootballCharacter* Player) const
{
    if (!Player) return nullptr;
    AStreetFootballCharacter* Best=nullptr; float BestScore=FLT_MAX;
    const FVector Forward=Player->GetActorForwardVector();
    for (AStreetFootballCharacter* Mate : GetPlayers())
    {
        if (!Mate || Mate==Player || TeamOf(Mate)!=TeamOf(Player)) continue;
        const FVector To=Mate->GetActorLocation()-Player->GetActorLocation();
        const float Distance=To.Size2D();
        if (Distance<1.f) continue;
        const float Score=FMath::Acos(FMath::Clamp(FVector::DotProduct(Forward,To.GetSafeNormal2D()),-1.f,1.f))*2.2f+Distance*.0035f+(Mate->bIsKeeper?2.f:0.f);
        if (Score<BestScore) { BestScore=Score; Best=Mate; }
    }
    return Best;
}
void AStreetFootballMatchManager::SwitchControlledPlayer(APlayerController* Controller)
{
    if (!Controller || !Ball) return;
    AStreetFootballCharacter* Best=nullptr; float BestDistance=FLT_MAX;
    for (AStreetFootballCharacter* P : GetPlayers())
    {
        if (!P || !P->Tags.Contains(FName("Falcons")) || P->bIsKeeper) continue;
        const float D=FVector::DistSquared2D(P->GetActorLocation(),Ball->GetActorLocation());
        if (D<BestDistance) { BestDistance=D; Best=P; }
    }
    if (Best && Controller->GetPawn()!=Best) Controller->Possess(Best);
}
void AStreetFootballMatchManager::PassBall(AStreetFootballCharacter* Player)
{
    if (!Ball || !Player || BallOwner!=Player) return;
    AStreetFootballCharacter* Target=BestPassTarget(Player);
    if (!Target) return;
    FVector Lead=Target->GetActorLocation()+Target->GetVelocity()*(FVector::Dist(Player->GetActorLocation(),Target->GetActorLocation())/1500.f)*.8f;
    FVector Direction=(Lead-Ball->GetActorLocation()).GetSafeNormal();
    BallOwner=nullptr; Ball->Kick(Direction,FMath::Clamp(FMath::Sqrt(3000.f+5.6f*FVector::Dist(Player->GetActorLocation(),Lead))*48.f,700.f,1900.f),.05f);
}
void AStreetFootballMatchManager::ShootBall(AStreetFootballCharacter* Player,float Charge,float SideAim)
{
    if (!Ball || !Player || BallOwner!=Player) return;
    const int32 Team=TeamOf(Player);
    FVector Goal=Player->GetActorLocation()+FVector(Team==0?4000.f:-4000.f,SideAim*100.f,0.f);
    const float Distance=FVector::Dist(Player->GetActorLocation(),Goal);
    const float Error=(1.f-Player->ShotSkill)*170.f+Distance*.015f;
    Goal.Y+=FMath::FRandRange(-Error*.5f,Error*.5f);
    FVector Direction=(Goal-Ball->GetActorLocation()).GetSafeNormal();
    const float Power=FMath::Clamp(Charge,0.f,1.f);
    BallOwner=nullptr; Ball->Kick(Direction,1300.f+Power*(800.f+Player->ShotSkill*700.f),.08f+Power*.3f);
}
void AStreetFootballMatchManager::PerformSkill(AStreetFootballCharacter* Player,FName SkillName)
{
    if (!Player || BallOwner!=Player || SkillCooldown>0.f) return;
    const int32 Team=TeamOf(Player);
    const float Speed=FMath::Max(Player->GetVelocity().Size2D(),250.f);
    FVector Forward=Player->GetActorForwardVector(); FVector Side(-Forward.Y,Forward.X,0.f);
    if (SkillName==FName("roulette")) Player->AddActorLocalRotation(FRotator(0,360,0));
    else if (SkillName==FName("elastico")) Player->LaunchCharacter(Side*FMath::Lerp(-180.f,420.f,.5f)+Forward*Speed*.25f,true,false);
    else if (SkillName==FName("rainbow")) { Ball->SetHeld(false); Ball->Kick(Forward,850.f,.42f); BallOwner=nullptr; }
    else Player->LaunchCharacter(Forward*Speed*.35f+Side*120.f,true,false);
    float Gain=3.f;
    for (AStreetFootballCharacter* Opponent : GetPlayers())
    {
        if (!Opponent || TeamOf(Opponent)==Team) continue;
        const float Distance=FVector::Dist2D(Player->GetActorLocation(),Opponent->GetActorLocation());
        if (Distance<360.f)
        {
            Gain=11.f;
            if (FVector::DotProduct(Opponent->GetActorLocation()-Player->GetActorLocation(),Forward)<0.f) Gain=17.f;
            break;
        }
    }
    if (SkillName==LastSkill[Team]) Gain*=.5f;
    AddSurgePoints(Team,Gain*(.7f+Player->DribbleSkill*.4f)); LastSkill[Team]=SkillName; SkillCooldown=.5f;
    Player->CurrentStreetSkill=SkillName;
}
void AStreetFootballMatchManager::AttemptTackle(AStreetFootballCharacter* Player,bool bSlide)
{
    if (!Player || Player==BallOwner || !Ball) return;
    Player->SetSprinting(bSlide);
    const float Reach=bSlide?125.f:90.f;
    if (FVector::Dist2D(Player->GetActorLocation(),Ball->GetActorLocation())>Reach) return;
    if (BallOwner && TeamOf(BallOwner)!=TeamOf(Player))
    {
        const float Chance=FMath::Clamp(.5f+(Player->DefenceSkill-BallOwner->DribbleSkill)*.6f,.08f,.92f);
        if (FMath::FRand()<Chance) { BallOwner=nullptr; Ball->Kick(Player->GetActorForwardVector(),500.f,.03f); AddSurgePoints(TeamOf(Player),5.f); }
    }
}
void AStreetFootballMatchManager::AddSurgePoints(int32 Team,float Points)
{
    float& Meter=Team==0?FalconsSurge:WolvesSurge;
    Meter=FMath::Min(SurgeThreshold,Meter+Points);
}
void AStreetFootballMatchManager::ActivateGamebreaker(AStreetFootballCharacter* Player)
{
    if (!Player || BallOwner!=Player) return;
    float& Meter=TeamOf(Player)==0?FalconsSurge:WolvesSurge;
    if (Meter<SurgeThreshold) return;
    Meter=0.f;
    UGameplayStatics::SetGlobalTimeDilation(GetWorld(),0.35f);
    TWeakObjectPtr<UWorld> WeakWorld=GetWorld();
    FTimerHandle RestoreHandle;
    GetWorld()->GetTimerManager().SetTimer(RestoreHandle,[WeakWorld]() { if (WeakWorld.IsValid()) UGameplayStatics::SetGlobalTimeDilation(WeakWorld.Get(),1.f); },0.9f,false);
    ShootBall(Player,1.f,Player->GetActorRightVector().Y>=0.f?1.f:-1.f);
}
