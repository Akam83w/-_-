#include "StreetPitch.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "UObject/ConstructorHelpers.h"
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
    static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (Cube.Succeeded()) Box->SetStaticMesh(Cube.Object);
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
    AddBox(FVector(HalfLength,0,WallHeight/2), FVector(35,HalfWidth,WallHeight/2), Wall, true);
    AddBox(FVector(-HalfLength,0,WallHeight/2), FVector(35,HalfWidth,WallHeight/2), Wall, true);
    AddBox(FVector(0,0,2), FVector(8,HalfWidth-50,2), Mark, false);
}
