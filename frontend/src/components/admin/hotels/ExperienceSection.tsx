import type {
    HotelExperienceFormData,
} from '../../../types/hotel'
import type { Experience } from '../../../types/master'

type ExperienceSectionProps = {
    experiences: Experience[]
    selectedExperiences: HotelExperienceFormData[]
    onChange: (
        experiences: HotelExperienceFormData[],
    ) => void
}

// カテゴリーごとの入力例
const DESCRIPTION_PLACEHOLDERS: Record<string, string> = {
    'dog-run':
        'ドッグランの広さや設備、利用条件',
    walking:
        '周辺の散歩コースや自然環境',
    water:
        '犬用プールの設備や利用可能期間',
    dining:
        '犬用メニューや記念日向けの食事',
    sightseeing:
        '周辺の犬同伴可能な観光施設',
}

function ExperienceSection({
    experiences,
    selectedExperiences,
    onChange,
}: ExperienceSectionProps) {

    // カテゴリーの選択・解除
    function toggleExperience(experienceId: string) {
        const isSelected = selectedExperiences.some(
            (experience) =>
                experience.experience_id === experienceId,
        )

        if (isSelected) {
            onChange(
                selectedExperiences.filter(
                    (experience) =>
                        experience.experience_id !== experienceId,
                ),
            )
            return
        }

        onChange([
            ...selectedExperiences,
            {
                experience_id: experienceId,
                description: '',
            },
        ])
    }

    // カテゴリーの説明文を更新
    function updateDescription(
        experienceId: string,
        description: string,
    ) {
        onChange(
            selectedExperiences.map((experience) =>
                experience.experience_id === experienceId
                    ? {
                        ...experience,
                        description,
                    }
                    : experience,
            ),
        )
    }

    return (
        <section
            aria-labelledby="experience-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="experience-heading"
                className="mb-4 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                体験カテゴリー
            </h2>

            <p className="mb-4 text-sm text-gray-600">
                宿で楽しめる体験カテゴリーを選択してください。
            </p>

            <div className="mb-4 flex items-center
                            justify-between gap-2">

                <span className="text-sm text-gray-500">
                    複数選択可能
                </span>

                <span
                    aria-live="polite"
                    className="text-sm font-medium text-green-700">
                    {selectedExperiences.length}
                    {' / '}
                    {experiences.length}件 選択中
                </span>

            </div>

            <div className="space-y-4">

                {experiences.map((experience) => {
                    const experienceId = String(experience.id)

                    const selectedExperience =
                        selectedExperiences.find(
                            (selected) =>
                                selected.experience_id === experienceId,
                        )

                    const isSelected =
                        selectedExperience !== undefined

                    return (
                        <div
                            key={experience.id}
                            className={`rounded-lg border p-4
                                ${
                                    isSelected
                                        ? 'border-green-300 bg-green-50'
                                        : 'border-gray-200 bg-white'
                                }`}>

                            {/* カテゴリー選択 */}
                            <label className="flex cursor-pointer
                                              items-center gap-3">

                                <input
                                    type="checkbox"
                                    checked={isSelected}
                                    onChange={() =>
                                        toggleExperience(experienceId)
                                    }
                                    className="h-5 w-5 shrink-0
                                               accent-green-600
                                               scheme-light cursor-pointer"
                                />

                                <span className="font-medium
                                                 text-gray-800">
                                    {experience.name}
                                </span>

                            </label>

                            {/* 説明文入力 */}
                            {selectedExperience && (
                                <div className="mt-4">

                                    <label
                                        htmlFor={`experience-description-${experienceId}`}
                                        className="mb-2 block text-sm
                                                   font-medium text-gray-700">

                                        体験の説明・選定理由

                                        <span className="ml-2 text-xs
                                                         text-red-600">
                                            必須
                                        </span>

                                    </label>

                                    <textarea
                                        id={`experience-description-${experienceId}`}
                                        required
                                        rows={4}
                                        value={selectedExperience.description}
                                        onChange={(event) =>
                                            updateDescription(
                                                experienceId,
                                                event.target.value,
                                            )
                                        }
                                        placeholder={
                                            DESCRIPTION_PLACEHOLDERS[
                                                experience.slug
                                            ] ??
                                            '体験の特徴や選定理由を入力してください'
                                        }
                                        className="w-full rounded-lg border
                                                   border-gray-300 bg-white
                                                   px-4 py-3 text-gray-800
                                                   focus:border-green-600
                                                   focus:outline-none
                                                   focus:ring-1
                                                   focus:ring-green-600"
                                    />

                                </div>
                            )}

                        </div>
                    )
                })}

            </div>

        </section>
    )
}

export default ExperienceSection