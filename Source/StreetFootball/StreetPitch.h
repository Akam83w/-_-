#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "StreetPitch.generated.h"

UENUM(BlueprintType)
enum class EStreetVenue : uint8
{
    IronYard,
    OldAlley,
    CityRooftop,
    RigaArena,
    WarehouseNight,
    NeonCourt
};
UCLASS()
class STREETFOOTBALL_API AStreetPitch : public AActor
{
    GENERATED_BODY()
public:
    AStreetPitch();
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Venue") EStreetVenue Venue = EStreetVenue::RigaArena;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Venue") float HalfLength = 2000.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Venue") float HalfWidth = 1300.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Venue") float WallHeight = 420.f;
    UFUNCTION(BlueprintCallable, Category="Venue") void BuildVenue();
protected:
    virtual void OnConstruction(const FTransform& Transform) override;
private:
    UPROPERTY() class USceneComponent* SceneRoot;
    void AddBox(FVector Location, FVector Extent, FLinearColor Color, bool bCollision);
};
