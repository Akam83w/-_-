#pragma once
#include "CoreMinimal.h"
#include "AIController.h"
#include "StreetFootballAIController.generated.h"

UCLASS()
class STREETFOOTBALL_API AStreetFootballAIController : public AAIController
{
    GENERATED_BODY()
public:
    AStreetFootballAIController();
    virtual void Tick(float DeltaSeconds) override;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="AI") float ThinkInterval = 0.18f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="AI") float SupportSpacing = 520.f;
private:
    float ThinkClock = 0.f;
    void ThinkStreetTactics();
};
