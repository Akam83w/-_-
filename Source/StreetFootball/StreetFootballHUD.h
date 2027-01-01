#pragma once
#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "StreetFootballHUD.generated.h"

UCLASS()
class STREETFOOTBALL_API AStreetFootballHUD : public AHUD
{
    GENERATED_BODY()
public:
    virtual void DrawHUD() override;
};
