#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "StreetBall.generated.h"

UCLASS()
class STREETFOOTBALL_API AStreetBall : public AActor
{
    GENERATED_BODY()
public:
    AStreetBall();
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly) class USphereComponent* Collision;
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly) class UStaticMeshComponent* Visual;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Ball") float BallRadius = 12.f;
    UFUNCTION(BlueprintCallable, Category="Ball") void Kick(FVector Direction, float Power, float Lift = 0.08f);
    UFUNCTION(BlueprintCallable, Category="Ball") void ResetBall(FVector Location);\n    UFUNCTION(BlueprintCallable, Category="Ball") void SetHeld(bool bHeld);
};
