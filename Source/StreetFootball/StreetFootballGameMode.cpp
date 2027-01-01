#include "StreetFootballGameMode.h"
#include "StreetFootballCharacter.h"
#include "StreetFootballAIController.h"
#include "StreetFootballMatchManager.h"
#include "StreetBall.h"
#include "StreetPitch.h"
#include "StreetFootballHUD.h"
#include "GameFramework/PlayerController.h"
#include "Engine/World.h"

AStreetFootballGameMode::AStreetFootballGameMode()
{
    DefaultPawnClass = nullptr;
    FootballerClass = AStreetFootballCharacter::StaticClass();
    BallClass = AStreetBall::StaticClass();
    PitchClass = AStreetPitch::StaticClass();
    HUDClass = AStreetFootballHUD::StaticClass();
    const TCHAR* Names[10] = {TEXT("سيف"),TEXT("كرّار"),TEXT("يونس"),TEXT("مصطفى"),TEXT("حيدر"),TEXT("آلان"),TEXT("عمر"),TEXT("إيثان"),TEXT("رامي"),TEXT("زيد")};
    const TCHAR* Nicks[10] = {TEXT("الصقر"),TEXT("المدفع"),TEXT("الجدار"),TEXT("البرق"),TEXT("القفاز"),TEXT("الساحر"),TEXT("المحرّك"),TEXT("الصخرة"),TEXT("القناص"),TEXT("الأخطبوط")};
    const int32 Stats[10][5] = {{86,90,80,55,20},{74,72,93,64,30},{72,60,70,91,62},{95,82,72,50,15},{66,55,58,70,92},{82,95,75,45,18},{83,76,78,80,35},{80,68,82,84,40},{79,80,89,52,22},{70,58,60,66,86}};
    for (int32 I=0; I<10; ++I)
    {
        FStreetRosterEntry E; E.Name=FText::FromString(Names[I]); E.Nickname=FText::FromString(Nicks[I]);
        E.Speed=Stats[I][0]; E.Dribble=Stats[I][1]; E.Shot=Stats[I][2]; E.Defence=Stats[I][3]; E.Keeper=Stats[I][4]; Roster.Add(E);
    }
}
void AStreetFootballGameMode::BeginPlay() { Super::BeginPlay(); SpawnStreetMatch(); }
void AStreetFootballGameMode::SpawnStreetMatch()
{
    if (!GetWorld() || !FootballerClass) return;
    if (PitchClass)
    {
        AStreetPitch* Pitch=GetWorld()->SpawnActor<AStreetPitch>(PitchClass,FVector::ZeroVector,FRotator::ZeroRotator);
        if (Pitch) { Pitch->Venue=Venue; Pitch->HalfLength=CourtHalfLength; Pitch->HalfWidth=CourtHalfWidth; Pitch->BuildVenue(); }
    }
    TArray<int32> Home=HomeRosterIds;
    Home.SetNum(5); for (int32 I=0; I<5; ++I) if (Home[I]<0 || Home[I]>=Roster.Num()) Home[I]=I;
    TArray<int32> Away; for (int32 I=0; I<Roster.Num(); ++I) if (!Home.Contains(I)) Away.Add(I);
    Away.SetNum(5);
    const FVector Formation[5]={FVector(-CourtHalfLength*.82f,0,0),FVector(-CourtHalfLength*.48f,-CourtHalfWidth*.48f,0),FVector(-CourtHalfLength*.48f,CourtHalfWidth*.48f,0),FVector(-CourtHalfLength*.16f,-CourtHalfWidth*.25f,0),FVector(-CourtHalfLength*.16f,CourtHalfWidth*.25f,0)};
    APlayerController* Human=GetWorld()->GetFirstPlayerController();
    for (int32 Team=0; Team<2; ++Team)
    {
        const TArray<int32>& IDs=Team==0?Home:Away;
        int32 KeeperSlot=0; for (int32 I=1; I<IDs.Num(); ++I) if (Roster[IDs[I]].Keeper>Roster[IDs[KeeperSlot]].Keeper) KeeperSlot=I;
        int32 FieldSlot=1;
        for (int32 Slot=0; Slot<5; ++Slot)
        {
            const int32 RosterId=IDs[Slot]; const int32 PositionSlot=Slot==KeeperSlot?0:FieldSlot++;
            FVector P=Formation[PositionSlot]; if (Team==1) P.X*=-1.f;
            FActorSpawnParameters Params; Params.SpawnCollisionHandlingOverride=ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn;
            AStreetFootballCharacter* Player=GetWorld()->SpawnActor<AStreetFootballCharacter>(FootballerClass,P+FVector(0,0,96),FRotator(0,Team==0?0.f:180.f,0.f),Params);
            if (!Player) continue;
            const FStreetRosterEntry& Data=Roster[RosterId];
            Player->Tags.Add(Team==0?FName("Falcons"):FName("Wolves"));
            Player->PlayerName=Data.Name; Player->Nickname=Data.Nickname; Player->ShirtNumber=RosterId+1; Player->bIsKeeper=Slot==KeeperSlot; Player->MatchStartLocation=P+FVector(0,0,96);
            Player->DribbleSkill=Data.Dribble/100.f; Player->ShotSkill=Data.Shot/100.f; Player->DefenceSkill=Data.Defence/100.f; Player->KeeperSkill=Data.Keeper/100.f;
            Player->MaxRunSpeed=500.f+Data.Speed*1.3f; Player->SprintSpeed=620.f+Data.Speed*1.4f;
            if (Team==0 && Slot==0 && Human) Human->Possess(Player);
            else { AStreetFootballAIController* AI=GetWorld()->SpawnActor<AStreetFootballAIController>(); if (AI) AI->Possess(Player); }
        }
    }
    if (BallClass) { FActorSpawnParameters Params; Params.SpawnCollisionHandlingOverride=ESpawnActorCollisionHandlingMethod::AlwaysSpawn; GetWorld()->SpawnActor<AActor>(BallClass,FVector(0,0,110),FRotator::ZeroRotator,Params); }
    AStreetFootballMatchManager* Manager=GetWorld()->SpawnActor<AStreetFootballMatchManager>(AStreetFootballMatchManager::StaticClass(),FVector::ZeroVector,FRotator::ZeroRotator);
    if (Manager) { Manager->MatchSeconds=MatchDuration; Manager->TimeRemaining=MatchDuration; Manager->GoalLimit=GoalLimit; Manager->CourtHalfLength=CourtHalfLength; }
}
