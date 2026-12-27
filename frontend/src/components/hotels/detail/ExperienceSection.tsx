import DetailSection from './DetailSection'
import { useState } from 'react'
import HotelImageModal from './HotelImageModal'
import type { HotelImageDetail } from '../../../types/hotel'
import type { PublicHotelDetail } from '../../../types/hotel'

type ExperienceSectionProps = {
    hotel: PublicHotelDetail
    selectedExperienceSlugs: string[]
}

function ExperienceSection({
    hotel,
    selectedExperienceSlugs,
}: ExperienceSectionProps) {

    // 拡大表示する画像の管理
    const [selectedImage, setSelectedImage] =
        useState<{
            image: HotelImageDetail
            imageNumber: number
            imageCount: number
        } | null>(null)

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
                                // 体験カテゴリーに関連する画像を取得
                                const experienceImages = hotel.hotel_images
                                    .filter(
                                        (image) =>
                                            image.experience_id === experience.experience_id,
                                    )
                                    .sort(
                                        (a, b) =>
                                            a.sort_order - b.sort_order ||
                                            a.id - b.id,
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

                                        {/* 体験カテゴリーに関連する画像 */}
                                        {experienceImages.length > 0 && (
                                            <div className="mt-4 grid grid-cols-1
                                                            gap-3 sm:grid-cols-2
                                                            lg:grid-cols-3">
                                                {experienceImages.map((image, index) => (
                                                    <div key={image.id} className="min-w-0">
                                                        <button
                                                            type="button"
                                                            onClick={() =>
                                                                setSelectedImage({
                                                                    image,
                                                                    imageNumber: index + 1,
                                                                    imageCount: experienceImages.length,
                                                                })
                                                            }
                                                            aria-label={
                                                                `${experience.name}の画像 ${index + 1}を拡大表示`
                                                            }
                                                            className="block w-full cursor-zoom-in
                                                                    overflow-hidden rounded-lg
                                                                    bg-gray-100"
                                                        >
                                                            <img
                                                                src={image.image_url}
                                                                alt={
                                                                    image.caption?.trim() ||
                                                                    `${experience.name}の画像 ${index + 1}`
                                                                }
                                                                loading="lazy"
                                                                className="aspect-video w-full
                                                                        object-cover"
                                                            />
                                                        </button>

                                                        {image.caption?.trim() && (
                                                            <p className="mt-2 whitespace-pre-wrap
                                                                        break-words text-sm
                                                                        text-gray-600">
                                                                {image.caption}
                                                            </p>
                                                        )}
                                                    </div>
                                                ))}
                                            </div>
                                        )}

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
            {/* 体験画像の拡大表示 */}
            {selectedImage && (
                <HotelImageModal
                    image={selectedImage.image}
                    hotelName={hotel.name}
                    imageNumber={selectedImage.imageNumber}
                    imageCount={selectedImage.imageCount}
                    onClose={() => setSelectedImage(null)}
                />
            )}
        </DetailSection>
    )
}

export default ExperienceSection