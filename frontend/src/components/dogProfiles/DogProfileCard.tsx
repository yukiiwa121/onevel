import type { DogProfile } from '../../types/dogProfile'
import { calculateDogAge } from '../../utils/dogAge'
import DogProfilePhoto from './DogProfilePhoto'

type DogProfileCardProps = {
    dogProfile: DogProfile
    isSelected: boolean
    onSelect: (id: number) => void
}

function DogProfileCard({
    dogProfile,
    isSelected,
    onSelect,
}: DogProfileCardProps) {
    const age = calculateDogAge(dogProfile.birthday)

    return (
        <button
            type="button"
            onClick={() => onSelect(dogProfile.id)}
            aria-pressed={isSelected}
            className={`flex h-full w-full min-w-0
                        flex-col items-center gap-2
                        rounded-2xl border-2 p-3
                        text-center transition-colors
                        focus-visible:outline-2
                        focus-visible:outline-offset-2
                        focus-visible:outline-green-600
                        sm:p-4
                        ${
                            isSelected
                                ? 'border-green-600 bg-green-50'
                                : 'border-gray-200 bg-white hover:border-green-400'
                        }`}
        >
            <DogProfilePhoto
                name={dogProfile.name}
                photoUrl={dogProfile.photo_url}
                className="h-16 w-16 rounded-full sm:h-24 sm:w-24"
            />

            <span
                className="w-full break-all
                           text-sm font-semibold
                           text-gray-900 sm:text-base"
            >
                {dogProfile.name}
            </span>

            <span
                className="w-full break-words
                           text-xs text-gray-600
                           sm:text-sm"
            >
                {dogProfile.dog_breed.name}
            </span>

            <span
                className={`mt-auto text-sm font-medium
                            ${
                                isSelected
                                    ? 'text-green-700'
                                    : 'text-gray-600'
                            }`}
            >
                {age}
            </span>
        </button>
    )
}

export default DogProfileCard