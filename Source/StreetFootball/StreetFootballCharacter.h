#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "StreetFootballCharacter.generated.h"

UCLASS()
class STREETFOOTBALL_API AStreetFootballCharacter : public ACharacter
{
    GENERATED_BODY()
public:
    AStreetFootballCharacter();\n    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Camera") TObjectPtr<class USpringArmComponent> CameraBoom;\n    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Camera") TObjectPtr<class UCameraComponent> FollowCamera;
    virtual void Tick(float DeltaSeconds) override;
    virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float Acceleration = 1100.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float MaxRunSpeed = 620.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float SprintSpeed = 760.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float TurnRate = 520.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float DribbleSkill = 0.75f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float ShotSkill = 0.75f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float DefenceSkill = 0.65f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float KeeperSkill = 0.5f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") int32 ShirtNumber = 1;\n    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") FText PlayerName;\n    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") FText Nickname;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") bool bIsKeeper = false;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Footballer") float Stamina = 1.f;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Footballer") FName CurrentStreetSkill = NAME_None;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Footballer") FVector DesiredMove = FVector::ZeroVector;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Footballer") bool bSprinting = false;
    UFUNCTION(BlueprintCallable, Category="Footballer") void SetMoveInput(FVector Direction);
    UFUNCTION(BlueprintCallable, Category="Footballer") void SetSprinting(bool bEnabled);
protected:
    virtual void BeginPlay() override;
private:
    FVector SmoothedVelocity = FVector::ZeroVector;
    void MoveForward(float Value);
    void MoveRight(float Value);\n    void HandlePass();\n    void HandleShootPressed();\n    void HandleShootReleased();\n    void HandleSkill();\n    void HandleGamebreaker();\n    void HandleTackle();\n    void HandleSprintPressed();\n    void HandleSprintReleased();\n    bool bChargingShot = false;\n    float ShotCharge = 0.f;
};
