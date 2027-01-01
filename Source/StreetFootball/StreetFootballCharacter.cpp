#include "StreetFootballCharacter.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"\n#include "GameFramework/PlayerController.h"\n#include "GameFramework/SpringArmComponent.h"\n#include "Camera/CameraComponent.h"\n#include "StreetFootballMatchManager.h"\n#include "Kismet/GameplayStatics.h"

AStreetFootballCharacter::AStreetFootballCharacter()
{
    PrimaryActorTick.bCanEverTick = true;
    GetCharacterMovement()->MaxWalkSpeed = MaxRunSpeed;
    GetCharacterMovement()->MaxAcceleration = Acceleration;
    GetCharacterMovement()->BrakingDecelerationWalking = 1900.f;
    GetCharacterMovement()->bOrientRotationToMovement = false;
    bUseControllerRotationYaw = false;\n    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));\n    CameraBoom->SetupAttachment(RootComponent);\n    CameraBoom->TargetArmLength = 850.f;\n    CameraBoom->SocketOffset = FVector(0.f, 0.f, 220.f);\n    CameraBoom->SetRelativeRotation(FRotator(-12.f, 0.f, 0.f));\n    CameraBoom->bUsePawnControlRotation = true;\n    FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));\n    FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);\n    FollowCamera->bUsePawnControlRotation = false;
}
void AStreetFootballCharacter::BeginPlay()
{
    Super::BeginPlay();
    GetCharacterMovement()->MaxWalkSpeed = MaxRunSpeed;
}
void AStreetFootballCharacter::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);\n    if (bChargingShot) ShotCharge = FMath::Min(1.f, ShotCharge + DeltaSeconds * 1.5f);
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
    PlayerInputComponent->BindAxis("MoveRight", this, &AStreetFootballCharacter::MoveRight);\n    PlayerInputComponent->BindAction("Pass", IE_Pressed, this, &AStreetFootballCharacter::HandlePass);\n    PlayerInputComponent->BindAction("Shoot", IE_Pressed, this, &AStreetFootballCharacter::HandleShootPressed);\n    PlayerInputComponent->BindAction("Shoot", IE_Released, this, &AStreetFootballCharacter::HandleShootReleased);\n    PlayerInputComponent->BindAction("Skill", IE_Pressed, this, &AStreetFootballCharacter::HandleSkill);\n    PlayerInputComponent->BindAction("Gamebreaker", IE_Pressed, this, &AStreetFootballCharacter::HandleGamebreaker);\n    PlayerInputComponent->BindAction("Tackle", IE_Pressed, this, &AStreetFootballCharacter::HandleTackle);\n    PlayerInputComponent->BindAction("Sprint", IE_Pressed, this, &AStreetFootballCharacter::HandleSprintPressed);\n    PlayerInputComponent->BindAction("Sprint", IE_Released, this, &AStreetFootballCharacter::HandleSprintReleased);
}

void AStreetFootballCharacter::HandlePass()
{
    if (AStreetFootballMatchManager* M=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass())))\n    {\n        if (M->BallOwner==this) M->PassBall(this);\n        else M->SwitchControlledPlayer(Cast<APlayerController>(GetController()));\n    }
}
void AStreetFootballCharacter::HandleShootPressed()
{
    AStreetFootballMatchManager* M=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass()));
    if (M && M->BallOwner==this) { bChargingShot=true; ShotCharge=0.f; } else HandleTackle();
}
void AStreetFootballCharacter::HandleShootReleased()
{
    if (!bChargingShot) return;
    bChargingShot=false;
    if (AStreetFootballMatchManager* M=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass()))) M->ShootBall(this,ShotCharge,0.f);
    ShotCharge=0.f;
}
void AStreetFootballCharacter::HandleSkill()
{
    AStreetFootballMatchManager* M=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass()));
    if (!M) return;
    const float ForwardDot=FVector::DotProduct(DesiredMove.GetSafeNormal(),GetActorForwardVector());
    const FName Skill=DesiredMove.IsNearlyZero()?FName("stepover"):(ForwardDot>.65f?FName("rainbow"):(ForwardDot<-.25f?FName("roulette"):FName("elastico")));
    M->PerformSkill(this,Skill);
}
void AStreetFootballCharacter::HandleGamebreaker()
{
    if (AStreetFootballMatchManager* M=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass()))) M->ActivateGamebreaker(this);
}
void AStreetFootballCharacter::HandleTackle()
{
    if (AStreetFootballMatchManager* M=Cast<AStreetFootballMatchManager>(UGameplayStatics::GetActorOfClass(GetWorld(),AStreetFootballMatchManager::StaticClass()))) M->AttemptTackle(this,GetVelocity().Size2D()>500.f);
}
\nvoid AStreetFootballCharacter::HandleSprintPressed() { SetSprinting(true); }\nvoid AStreetFootballCharacter::HandleSprintReleased() { SetSprinting(false); }\n