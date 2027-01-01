#include "StreetBall.h"
#include "Components/SphereComponent.h"
#include "Components/StaticMeshComponent.h"
#include "UObject/ConstructorHelpers.h"

AStreetBall::AStreetBall()
{
    PrimaryActorTick.bCanEverTick = false;
    Collision = CreateDefaultSubobject<USphereComponent>(TEXT("BallCollision"));
    SetRootComponent(Collision);
    Collision->InitSphereRadius(BallRadius);
    Collision->SetSimulatePhysics(true);
    Collision->SetEnableGravity(true);
    Collision->SetLinearDamping(0.22f);
    Collision->SetAngularDamping(0.35f);
    Collision->SetCollisionProfileName(TEXT("PhysicsActor"));
    Visual = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("BallVisual"));
    Visual->SetupAttachment(Collision);
    Visual->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));
    if (SphereMesh.Succeeded()) Visual->SetStaticMesh(SphereMesh.Object);
    Visual->SetRelativeScale3D(FVector(0.24f));
}
void AStreetBall::Kick(FVector Direction, float Power, float Lift)
{
    Direction.Z = 0.f;
    if (Direction.IsNearlyZero()) Direction = GetActorForwardVector();
    Direction.Normalize();
    Direction.Z = FMath::Clamp(Lift, 0.f, 0.55f);
    Collision->SetSimulatePhysics(true);
    Collision->WakeAllRigidBodies();
    Collision->AddImpulse(Direction.GetSafeNormal() * FMath::Clamp(Power, 100.f, 2400.f), NAME_None, true);
}
void AStreetBall::SetHeld(bool bHeld)
{
    Collision->SetSimulatePhysics(!bHeld);
    if (bHeld) { Collision->SetPhysicsLinearVelocity(FVector::ZeroVector); Collision->SetPhysicsAngularVelocityInDegrees(FVector::ZeroVector); }
}
void AStreetBall::ResetBall(FVector Location)
{
    Collision->SetSimulatePhysics(true);
    Collision->SetPhysicsLinearVelocity(FVector::ZeroVector);
    Collision->SetPhysicsAngularVelocityInDegrees(FVector::ZeroVector);
    SetActorLocation(Location, false, nullptr, ETeleportType::TeleportPhysics);
}
