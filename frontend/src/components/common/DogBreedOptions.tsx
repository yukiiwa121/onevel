import type { DogBreed, DogSize } from '../../types/master'

type DogBreedOptionsProps = {
    dogBreeds: DogBreed[]
}

const SIZE_LABELS: Record<DogSize, string> = {
    small: '小型犬',
    medium: '中型犬',
    large: '大型犬',
    giant: '超大型犬',
}

const SIZE_ORDER: DogSize[] = [
    'small',
    'medium',
    'large',
    'giant',
]

function DogBreedOptions({
    dogBreeds,
}: DogBreedOptionsProps) {
    return (
        <>
            {SIZE_ORDER.map((size) => {
                const breeds = dogBreeds.filter(
                    (breed) => breed.size === size,
                )

                if (breeds.length === 0) {
                    return null
                }

                return (
                    <optgroup
                        key={size}
                        label={SIZE_LABELS[size]}
                    >
                        {breeds.map((breed) => (
                            <option
                                key={breed.id}
                                value={breed.id}
                            >
                                {breed.name}
                            </option>
                        ))}
                    </optgroup>
                )
            })}
        </>
    )
}

export default DogBreedOptions