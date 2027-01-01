#include "StreetFootballCharacter.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"

AStreetFootballCharacter::AStreetFootballCharacter()
{
    PrimaryActorTick.bCanEverTick = true;
    GetCharacterMovement()->MaxWalkSpeed = MaxRunSpeed;
    GetCharacterMovement()->MaxAcceleration = Acceleration;
    GetCharacterMovement()->BrakingDecelerationWalking = 1900.f;
    GetCharacterMovement()->bOrientRotationToMovement = false;
    bUseControllerRotationYaw = false;
}
void AStreetFootballCharacter::BeginPlay()
{
    Super::BeginPlay();
    GetCharacterMovement()->MaxWalkSpeed = MaxRunSpeed;
}
void AStreetFootballCharacter::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    const float TargetSpeed = bSprinting ? SprintSpeed : MaxRunSpeed;
    GetCharacterMovement()->MaxWalkSpeed = FMath::FInterpTo(GetCharacterMovement()->MaxWalkSpeed, TargetSpeed, DeltaSeconds, 4.f);
    if (bSprinting && GetVelocity().Size2D() > 300.f) Stamina = FMath::Max(0.f, Stamina - DeltaSeconds * 0.09f);
    else Stamina = FMath::Min(1.f, Stamina + DeltaSeconds * 0.07f);
    if (!DesiredMove.IsNearlyZero())
    {
        const FRotator TargetRotation = DesiredMove.ToOrientationRotator();
        const float SpeedFactor = FMath::Clamp(GetVelocity().Size2D() / SprintSpeed, 0.f, 1.f);
        const float EffectiveTurnRate = FMath::Lerp(TurnRate, TurnRate * 0.48f, SpeedFactor);
        SetActorRotation(FMath::RInterpConstantTo(GetActorRotation(), TargetRotation, DeltaSeconds, EffectiveTurnRate));
    }
}
void AStreetFootballCharacter::SetMoveInput(FVector Direction)
{
    Direction.Z = 0.f;
    DesiredMove = Direction.GetClampedToMaxSize(1.f);
    if (Controller && !DesiredMove.IsNearlyZero())
    {
        const FRotator ControlYaw(0.f, Controller->GetControlRotation().Yaw, 0.f);
        const FVector Forward = FRotationMatrix(ControlYaw).GetUnitAxis(EAxis::X);
        const FVector Right = FRotationMatrix(ControlYaw).GetUnitAxis(EAxis::Y);
        AddMovementInput(Forward, DesiredMove.X);
        AddMovementInput(Right, DesiredMove.Y);
    }
}
void AStreetFootballCharacter::SetSprinting(bool bEnabled) { bSprinting = bEnabled; }
void AStreetFootballCharacter::MoveForward(float Value) { SetMoveInput(FVector(Value, DesiredMove.Y, 0.f)); }
void AStreetFootballCharacter::MoveRight(float Value) { SetMoveInput(FVector(DesiredMove.X, Value, 0.f)); }
void AStreetFootballCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);
    PlayerInputComponent->BindAxis("MoveForward", this, &AStreetFootballCharacter::MoveForward);
    PlayerInputComponent->BindAxis("MoveRight", this, &AStreetFootballCharacter::MoveRight);
}
