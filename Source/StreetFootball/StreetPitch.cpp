#include "StreetPitch.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/SpotLightComponent.h"
#include "Materials/MaterialInstanceDynamic.h"

AStreetPitch::AStreetPitch()
{
    PrimaryActorTick.bCanEverTick = false;
    SceneRoot = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
    SetRootComponent(SceneRoot);
}

void AStreetPitch::OnConstruction(const FTransform& Transform)
{
    Super::OnConstruction(Transform);
    BuildVenue();
}

void AStreetPitch::AddBox(FVector Location, FVector Extent, FLinearColor Color, bool bCollision)
{
    UStaticMeshComponent* Box = NewObject<UStaticMeshComponent>(this);
    Box->SetupAttachment(SceneRoot);
    UStaticMesh* Cube = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (Cube) Box->SetStaticMesh(Cube);
    Box->SetRelativeLocation(Location);
    Box->SetRelativeScale3D(Extent / 50.f);
    Box->SetCollisionEnabled(bCollision ? ECollisionEnabled::QueryAndPhysics : ECollisionEnabled::NoCollision);
    Box->SetCastShadow(true);

    UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    UMaterialInstanceDynamic* Mat = Base ? UMaterialInstanceDynamic::Create(Base, this) : nullptr;
    if (Mat)
    {
        Mat->SetVectorParameterValue(TEXT("Color"), Color);
        Box->SetMaterial(0, Mat);
    }
    AddInstanceComponent(Box);
    Box->RegisterComponent();
}

void AStreetPitch::BuildVenue()
{
    TArray<UActorComponent*> OldMeshes = GetComponentsByClass(UStaticMeshComponent::StaticClass());
    for (UActorComponent* C : OldMeshes) C->DestroyComponent();
    TArray<UActorComponent*> OldPoints = GetComponentsByClass(UPointLightComponent::StaticClass());
    for (UActorComponent* C : OldPoints) C->DestroyComponent();
    TArray<UActorComponent*> OldSpots = GetComponentsByClass(USpotLightComponent::StaticClass());
    for (UActorComponent* C : OldSpots) C->DestroyComponent();

    FLinearColor Floor(0.055f, 0.065f, 0.075f, 1.f);
    FLinearColor Wall(0.075f, 0.085f, 0.095f, 1.f);
    FLinearColor Metal(0.20f, 0.24f, 0.27f, 1.f);
    FLinearColor Mark(0.82f, 0.86f, 0.88f, 1.f);
    FLinearColor Seat(0.12f, 0.15f, 0.18f, 1.f);
    FLinearColor AdA(0.72f, 0.12f, 0.08f, 1.f);
    FLinearColor AdB(0.08f, 0.32f, 0.62f, 1.f);

    if (Venue == EStreetVenue::OldAlley)
    {
        Floor = FLinearColor(0.20f, 0.14f, 0.10f);
        Wall = FLinearColor(0.30f, 0.20f, 0.13f);
        Metal = FLinearColor(0.22f, 0.19f, 0.16f);
        Mark = FLinearColor(0.95f, 0.76f, 0.48f);
        Seat = FLinearColor(0.25f, 0.16f, 0.11f);
        AdA = FLinearColor(0.55f, 0.22f, 0.08f);
        AdB = FLinearColor(0.16f, 0.28f, 0.18f);
    }
    else if (Venue == EStreetVenue::CityRooftop || Venue == EStreetVenue::NeonCourt)
    {
        Floor = FLinearColor(0.025f, 0.075f, 0.12f);
        Wall = FLinearColor(0.055f, 0.075f, 0.10f);
        Metal = FLinearColor(0.12f, 0.17f, 0.21f);
        Mark = FLinearColor(0.95f, 0.18f, 0.48f);
        Seat = FLinearColor(0.07f, 0.10f, 0.15f);
        AdA = FLinearColor(0.72f, 0.05f, 0.35f);
        AdB = FLinearColor(0.02f, 0.48f, 0.62f);
    }

    // Six selectable event-venue palettes, including the supplied Riga photo layout.
    if (Venue == EStreetVenue::RigaArena)
    {
        Floor = FLinearColor(0.105f, 0.115f, 0.12f);
        Wall = FLinearColor(0.035f, 0.045f, 0.055f);
        Metal = FLinearColor(0.28f, 0.31f, 0.34f);
        Mark = FLinearColor(0.92f, 0.92f, 0.88f);
        Seat = FLinearColor(0.10f, 0.13f, 0.16f);
        AdA = FLinearColor(0.78f, 0.10f, 0.08f);
        AdB = FLinearColor(0.06f, 0.36f, 0.72f);
    }
    else if (Venue == EStreetVenue::WarehouseNight)
    {
        Floor = FLinearColor(0.12f, 0.13f, 0.14f);
        Wall = FLinearColor(0.08f, 0.09f, 0.10f);
        Metal = FLinearColor(0.24f, 0.25f, 0.26f);
        Mark = FLinearColor(0.90f, 0.78f, 0.42f);
        Seat = FLinearColor(0.12f, 0.13f, 0.14f);
        AdA = FLinearColor(0.80f, 0.28f, 0.04f);
        AdB = FLinearColor(0.12f, 0.28f, 0.38f);
    }

    // Court slab and perimeter walls.
    AddBox(FVector(0, 0, -35), FVector(HalfLength, HalfWidth, 35), Floor, true);
    AddBox(FVector(0, HalfWidth, WallHeight / 2), FVector(HalfLength, 35, WallHeight / 2), Wall, true);
    AddBox(FVector(0, -HalfWidth, WallHeight / 2), FVector(HalfLength, 35, WallHeight / 2), Wall, true);

    const float GoalHalf = 240.f;
    const float SideSpan = HalfWidth - GoalHalf;
    for (float End : { -1.f, 1.f })
    {
        AddBox(FVector(End * HalfLength, (GoalHalf + HalfWidth) / 2.f, WallHeight / 2), FVector(35, SideSpan / 2.f, WallHeight / 2), Wall, true);
        AddBox(FVector(End * HalfLength, -(GoalHalf + HalfWidth) / 2.f, WallHeight / 2), FVector(35, SideSpan / 2.f, WallHeight / 2), Wall, true);
        AddBox(FVector(End * (HalfLength + 100.f), 0, WallHeight / 2), FVector(35, GoalHalf, WallHeight / 2), Wall, true);
        AddBox(FVector(End * HalfLength, GoalHalf, WallHeight / 2), FVector(24, 8, WallHeight / 2), Mark, false);
        AddBox(FVector(End * HalfLength, -GoalHalf, WallHeight / 2), FVector(24, 8, WallHeight / 2), Mark, false);
        AddBox(FVector(End * HalfLength, 0, WallHeight), FVector(24, GoalHalf, 12), Mark, false);
    }

    // Painted court markings.
    AddBox(FVector(0, 0, 2), FVector(8, HalfWidth - 50, 2), Mark, false);
    AddBox(FVector(0, 0, 2), FVector(HalfLength - 50, 8, 2), Mark, false);
    AddBox(FVector(0, 0, 2), FVector(8, 8, 2), Mark, false);

    // Enclosed steel cage: corner uprights, dense vertical mesh bars and top rails.
    const float CageTop = WallHeight + 520.f;
    const float BarRadius = 7.f;
    for (float X : { -HalfLength, HalfLength })
    {
        for (float Y : { -HalfWidth, HalfWidth })
            AddBox(FVector(X, Y, CageTop / 2.f), FVector(BarRadius, BarRadius, CageTop / 2.f), Metal, true);
    }
    for (float Y : { -HalfWidth, HalfWidth })
    {
        for (float X = -HalfLength + 100.f; X < HalfLength; X += 110.f)
            AddBox(FVector(X, Y, CageTop / 2.f), FVector(BarRadius, BarRadius, CageTop / 2.f), Metal, false);
        AddBox(FVector(0, Y, CageTop), FVector(HalfLength, 10.f, 10.f), Metal, false);
        for (float Z = WallHeight + 70.f; Z < CageTop; Z += 95.f)
            AddBox(FVector(0, Y, Z), FVector(HalfLength, 6.f, 6.f), Metal, false);
    }
    for (float X : { -HalfLength, HalfLength })
    {
        for (float Y = -HalfWidth + 100.f; Y < HalfWidth; Y += 110.f)
            AddBox(FVector(X, Y, CageTop / 2.f), FVector(BarRadius, BarRadius, CageTop / 2.f), Metal, false);
        AddBox(FVector(X, 0, CageTop), FVector(10.f, HalfWidth, 10.f), Metal, false);
    }

    // Compact stepped spectator terraces outside both long sides.
    for (float Side : { -1.f, 1.f })
    {
        for (int32 Tier = 0; Tier < 3; ++Tier)
        {
            const float TierY = Side * (HalfWidth + 150.f + Tier * 105.f);
            const float TierZ = 65.f + Tier * 75.f;
            AddBox(FVector(0, TierY, TierZ), FVector(HalfLength * 0.88f, 48.f, 32.f), Seat, true);
            AddBox(FVector(0, TierY - Side * 42.f, TierZ + 38.f), FVector(HalfLength * 0.88f, 8.f, 5.f), Metal, false);
        }
    }

    // Instanced low-detail spectator silhouettes: hundreds of figures at low draw-call cost.
    UStaticMesh* BodyMesh = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
    UStaticMesh* HeadMesh = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Sphere.Sphere"));
    UMaterialInterface* CrowdBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    const FLinearColor JerseyColors[5] = {
        FLinearColor(0.12f, 0.22f, 0.38f), FLinearColor(0.62f, 0.12f, 0.10f),
        FLinearColor(0.72f, 0.68f, 0.52f), FLinearColor(0.12f, 0.34f, 0.24f),
        FLinearColor(0.28f, 0.25f, 0.32f)
    };
    UInstancedStaticMeshComponent* CrowdBodies[5] = {};
    for (int32 ColorIndex = 0; ColorIndex < 5; ++ColorIndex)
    {
        CrowdBodies[ColorIndex] = NewObject<UInstancedStaticMeshComponent>(this);
        CrowdBodies[ColorIndex]->SetupAttachment(SceneRoot);
        CrowdBodies[ColorIndex]->SetStaticMesh(BodyMesh);
        CrowdBodies[ColorIndex]->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        CrowdBodies[ColorIndex]->SetCastShadow(false);
        if (CrowdBase)
        {
            UMaterialInstanceDynamic* CrowdMat = UMaterialInstanceDynamic::Create(CrowdBase, this);
            CrowdMat->SetVectorParameterValue(TEXT("Color"), JerseyColors[ColorIndex]);
            CrowdBodies[ColorIndex]->SetMaterial(0, CrowdMat);
        }
        AddInstanceComponent(CrowdBodies[ColorIndex]);
        CrowdBodies[ColorIndex]->RegisterComponent();
    }
    UInstancedStaticMeshComponent* CrowdHeads = NewObject<UInstancedStaticMeshComponent>(this);
    CrowdHeads->SetupAttachment(SceneRoot);
    CrowdHeads->SetStaticMesh(HeadMesh);
    CrowdHeads->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    CrowdHeads->SetCastShadow(false);
    if (CrowdBase)
    {
        UMaterialInstanceDynamic* SkinMat = UMaterialInstanceDynamic::Create(CrowdBase, this);
        SkinMat->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.48f, 0.32f, 0.23f));
        CrowdHeads->SetMaterial(0, SkinMat);
    }
    AddInstanceComponent(CrowdHeads);
    CrowdHeads->RegisterComponent();

    FRandomStream CrowdRandom(7319);
    for (float Side : { -1.f, 1.f })
    {
        for (int32 Tier = 0; Tier < 3; ++Tier)
        {
            const float TierY = Side * (HalfWidth + 150.f + Tier * 105.f);
            const float TierZ = 65.f + Tier * 75.f;
            for (int32 Person = 0; Person < 28; ++Person)
            {
                const float X = -HalfLength * 0.82f + (2.f * HalfLength * 0.82f) * Person / 27.f;
                const float Y = TierY + Side * 68.f + CrowdRandom.FRandRange(-18.f, 18.f);
                const float Z = TierZ + 84.f + CrowdRandom.FRandRange(-5.f, 8.f);
                const float Scale = CrowdRandom.FRandRange(0.88f, 1.12f);
                const int32 Jersey = CrowdRandom.RandRange(0, 4);
                CrowdBodies[Jersey]->AddInstance(FTransform(
                    FRotator(0.f, CrowdRandom.FRandRange(-9.f, 9.f), 0.f),
                    FVector(X, Y, Z), FVector(0.25f * Scale, 0.25f * Scale, 0.48f * Scale)));
                CrowdHeads->AddInstance(FTransform(FRotator::ZeroRotator,
                    FVector(X, Y, Z + 55.f * Scale), FVector(0.20f * Scale)));
            }
        }
        for (int32 Panel = 0; Panel < 8; ++Panel)
        {
            const float X = -HalfLength * 0.82f + Panel * (HalfLength * 1.64f / 7.f);
            AddBox(FVector(X, Side * (HalfWidth - 28.f), 105.f),
                FVector(HalfLength * 0.095f, 12.f, 62.f),
                (Panel % 2 == 0) ? AdA : AdB, false);
        }
    }
    if (Venue == EStreetVenue::RigaArena || Venue == EStreetVenue::WarehouseNight)
    {
        for (float X : { -HalfLength * 0.78f, HalfLength * 0.78f })
            for (float Y : { -HalfWidth - 360.f, HalfWidth + 360.f })
            {
                AddBox(FVector(X, Y, CageTop * 0.62f), FVector(7.f, 7.f, CageTop * 0.62f), Metal, false);
                AddBox(FVector(X, Y, CageTop * 0.78f), FVector(8.f, 5.f, 210.f),
                    (X < 0) ? AdA : AdB, false);
            }
    }

    // Four high-mounted floodlights aimed down onto the playing surface.
    for (float X : { -HalfLength * 0.82f, HalfLength * 0.82f })
    {
        for (float Y : { -HalfWidth - 430.f, HalfWidth + 430.f })
        {
            const FVector Position(X, Y, CageTop + 220.f);
            UPointLightComponent* Glow = NewObject<UPointLightComponent>(this);
            Glow->SetupAttachment(SceneRoot);
            Glow->SetRelativeLocation(Position);
            Glow->SetIntensity(18000.f);
            Glow->SetAttenuationRadius(HalfLength * 1.5f);
            Glow->SetLightColor(FLinearColor(0.78f, 0.86f, 1.f));
            Glow->SetCastShadows(true);
            AddInstanceComponent(Glow);
            Glow->RegisterComponent();

            USpotLightComponent* Beam = NewObject<USpotLightComponent>(this);
            Beam->SetupAttachment(SceneRoot);
            Beam->SetRelativeLocation(Position);
            Beam->SetRelativeRotation((FVector(0, 0, 100.f) - Position).Rotation());
            Beam->SetIntensity(42000.f);
            Beam->SetAttenuationRadius(HalfLength * 1.8f);
            Beam->SetInnerConeAngle(24.f);
            Beam->SetOuterConeAngle(48.f);
            Beam->SetLightColor(FLinearColor(0.88f, 0.92f, 1.f));
            Beam->SetCastShadows(true);
            AddInstanceComponent(Beam);
            Beam->RegisterComponent();
        }
    }
}
