#include "StreetPitch.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"

#include "Materials/MaterialInstanceDynamic.h"

AStreetPitch::AStreetPitch()
{
    PrimaryActorTick.bCanEverTick = false;
    SceneRoot = CreateDefaultSubobject<USceneComponent>(TEXT("Root")); SetRootComponent(SceneRoot);
}
void AStreetPitch::OnConstruction(const FTransform& Transform) { Super::OnConstruction(Transform); BuildVenue(); }
void AStreetPitch::AddBox(FVector Location, FVector Extent, FLinearColor Color, bool bCollision)
{
    UStaticMeshComponent* Box = NewObject<UStaticMeshComponent>(this);
    Box->SetupAttachment(SceneRoot);
    UStaticMesh* Cube=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (Cube) Box->SetStaticMesh(Cube);
    Box->SetRelativeLocation(Location); Box->SetRelativeScale3D(Extent / 50.f);
    Box->SetCollisionEnabled(bCollision ? ECollisionEnabled::QueryAndPhysics : ECollisionEnabled::NoCollision);
    UMaterialInstanceDynamic* Mat = UMaterialInstanceDynamic::Create(LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")), this);
    if (Mat) { Mat->SetVectorParameterValue(TEXT("Color"), Color); Box->SetMaterial(0, Mat); }
    AddInstanceComponent(Box); Box->RegisterComponent();
}
void AStreetPitch::BuildVenue()
{
    TArray<UActorComponent*> Existing = GetComponentsByClass(UStaticMeshComponent::StaticClass());
    for (UActorComponent* C : Existing) { C->DestroyComponent(); }
    FLinearColor Floor(0.075f,0.085f,0.10f,1.f), Wall(0.20f,0.09f,0.07f,1.f), Mark(0.75f,0.82f,0.86f,1.f);
    if (Venue == EStreetVenue::OldAlley) { Floor=FLinearColor(0.20f,0.14f,0.10f); Wall=FLinearColor(0.40f,0.28f,0.17f); Mark=FLinearColor(0.95f,0.76f,0.48f); }
    if (Venue == EStreetVenue::CityRooftop) { Floor=FLinearColor(0.025f,0.09f,0.15f); Wall=FLinearColor(0.08f,0.10f,0.14f); Mark=FLinearColor(0.95f,0.18f,0.48f); }
    AddBox(FVector(0,0,-35), FVector(HalfLength,HalfWidth,35), Floor, true);
    AddBox(FVector(0,HalfWidth,WallHeight/2), FVector(HalfLength,35,WallHeight/2), Wall, true);
    AddBox(FVector(0,-HalfWidth,WallHeight/2), FVector(HalfLength,35,WallHeight/2), Wall, true);
    const float GoalHalf=240.f;
    const float SideSpan=HalfWidth-GoalHalf;
    for (float End : {-1.f,1.f})
    {
        AddBox(FVector(End*HalfLength,(GoalHalf+HalfWidth)/2.f,WallHeight/2),FVector(35,SideSpan/2.f,WallHeight/2),Wall,true);
        AddBox(FVector(End*HalfLength,-(GoalHalf+HalfWidth)/2.f,WallHeight/2),FVector(35,SideSpan/2.f,WallHeight/2),Wall,true);
        AddBox(FVector(End*(HalfLength+100.f),0,WallHeight/2),FVector(35,GoalHalf,WallHeight/2),Wall,true);
        AddBox(FVector(End*HalfLength,GoalHalf,WallHeight/2),FVector(24,8,WallHeight/2),Mark,false);
        AddBox(FVector(End*HalfLength,-GoalHalf,WallHeight/2),FVector(24,8,WallHeight/2),Mark,false);
        AddBox(FVector(End*HalfLength,0,WallHeight),FVector(24,GoalHalf,12),Mark,false);
    }
    AddBox(FVector(0,0,2), FVector(8,HalfWidth-50,2), Mark, false);
    AddBox(FVector(0,0,2), FVector(HalfLength-50,8,2), Mark, false);
}
