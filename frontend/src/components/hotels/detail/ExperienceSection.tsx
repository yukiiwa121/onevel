import DetailSection from './DetailSection'
import type { PublicHotelDetail } from '../../../types/hotel'

type ExperienceSectionProps = {
    hotel: PublicHotelDetail
    selectedExperienceSlugs: string[]
}

function ExperienceSection({
    hotel,
    selectedExperienceSlugs,
}: ExperienceSectionProps) {
    return (
        <DetailSection
            id="experience"
            title="魅力・体験"
        >
            <div className="space-y-6">

                {/* 宿の紹介 */}
                <div>
                    <h3 className="mb-3 font-bold text-gray-700">
                        宿の紹介
                    </h3>

                    <p className="whitespace-pre-wrap break-words
                                  text-sm leading-relaxed text-gray-700">
                        {hotel.description?.trim()
                            ? hotel.description
                            : '宿の紹介は登録されていません。'}
                    </p>
                </div>

                {/* 体験カテゴリー */}
                <div className="border-t border-gray-200 pt-6">
                    <h3 className="mb-4 font-bold text-gray-700">
                        愛犬と楽しめる体験
                    </h3>

                    {hotel.hotel_experiences.length === 0 ? (
                        <p className="text-sm text-gray-500">
                            体験情報は登録されていません。
                        </p>
                    ) : (
                        <div className="space-y-4">
                            {hotel.hotel_experiences.map((experience) => {
                                const isSelected =
                                    selectedExperienceSlugs.includes(
                                        experience.slug,
                                    )

                                return (
                                    <div
                                        key={experience.experience_id}
                                        className={`rounded-lg border p-4 ${
                                            isSelected
                                                ? 'border-green-600 bg-green-50'
                                                : 'border-gray-200 bg-gray-50'
                                        }`}
                                    >
                                        <div className="mb-3 flex flex-wrap
                                                        items-center gap-2">
                                            <h4 className="font-bold text-green-800">
                                                {experience.name}
                                            </h4>

                                            {isSelected && (
                                                <span className="rounded-full
                                                                 bg-green-100
                                                                 px-3 py-1 text-xs
                                                                 font-medium
                                                                 text-green-800">
                                                    検索時に選択
                                                </span>
                                            )}
                                        </div>

                                        <p className="whitespace-pre-wrap
                                                      break-words text-sm
                                                      leading-relaxed
                                                      text-gray-700">
                                            {experience.description}
                                        </p>
                                    </div>
                                )
                            })}
                        </div>
                    )}
                </div>
            </div>
        </DetailSection>
    )
}

export default ExperienceSection