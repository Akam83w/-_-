#include "StreetFootballHUD.h"
#include "StreetFootballMatchManager.h"
#include "Kismet/GameplayStatics.h"
#include "Engine/Canvas.h"
#include "CanvasItem.h"
#include "Engine/Font.h"

void AStreetFootballHUD::DrawHUD()
{
    Super::DrawHUD();
    if (!Canvas) return;
    AStreetFootballMatchManager* M=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass()));
    if (!M) return;
    UFont* Font=GEngine?GEngine->GetMediumFont():nullptr;
    if (!Font) return;
    const float W=Canvas->SizeX;
    const FString Score=FString::Printf(TEXT("FALCONS  %d  -  %d  WOLVES"),M->FalconsScore,M->WolvesScore);
    const FString Time=M->bGoldenGoal?TEXT("GOLDEN GOAL"):FString::Printf(TEXT("%02d:%02d"),FMath::FloorToInt(M->TimeRemaining)/60,FMath::FloorToInt(M->TimeRemaining)%60);
    Canvas->DrawText(Font,Score,W*.5f-160.f,24.f,1.25f,1.25f);
    Canvas->DrawText(Font,Time,W*.5f-35.f,62.f,1.f,1.f);
    const float BarW=180.f, BarH=12.f, Y=96.f;
    FCanvasTileItem BackL(FVector2D(W*.5f-190.f,Y),FVector2D(BarW,BarH),FLinearColor(.08f,.08f,.1f,1.f)); BackL.BlendMode=SE_BLEND_Translucent; Canvas->DrawItem(BackL);
    FCanvasTileItem FillL(FVector2D(W*.5f-190.f,Y),FVector2D(BarW*(M->FalconsSurge/M->SurgeThreshold),BarH),FLinearColor(1.f,.55f,.08f,1.f)); FillL.BlendMode=SE_BLEND_Translucent; Canvas->DrawItem(FillL);
    FCanvasTileItem BackR(FVector2D(W*.5f+10.f,Y),FVector2D(BarW,BarH),FLinearColor(.08f,.08f,.1f,1.f)); BackR.BlendMode=SE_BLEND_Translucent; Canvas->DrawItem(BackR);
    FCanvasTileItem FillR(FVector2D(W*.5f+10.f,Y),FVector2D(BarW*(M->WolvesSurge/M->SurgeThreshold),BarH),FLinearColor(.08f,.35f,.85f,1.f)); FillR.BlendMode=SE_BLEND_Translucent; Canvas->DrawItem(FillR);
}
