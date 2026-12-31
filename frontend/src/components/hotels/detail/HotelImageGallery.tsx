import { useEffect, useState } from 'react'
import HotelImageModal from './HotelImageModal'
import type { HotelImageDetail } from '../../../types/hotel'

type HotelImageGalleryProps = {
    images: HotelImageDetail[]
    hotelName: string
}

// 自動スライドの間隔（5秒）
const SLIDE_INTERVAL = 5000
// スライドアニメーション時間（1.5秒）
const SLIDE_DURATION = 1500

function HotelImageGallery({
    images,
    hotelName,
}: HotelImageGalleryProps) {
    const [currentIndex, setCurrentIndex] = useState(0)
    const [isSliding, setIsSliding] = useState(false)
    const [isModalOpen, setIsModalOpen] = useState(false)
    const [isAutoPlaying] = useState(
        () => !window.matchMedia(
            '(prefers-reduced-motion: reduce)',
        ).matches,
    )

    const imageCount = images.length

    const activeIndex =
        imageCount > 0
            ? currentIndex % imageCount
            : 0

    const currentImage = images[activeIndex]

    // 次のスライド画像
    const nextImage =
        imageCount > 1
            ? images[(activeIndex + 1) % imageCount]
            : undefined

    // 自動スライド
    useEffect(() => {
        if (
            !isAutoPlaying ||
            imageCount <= 1 ||
            isModalOpen ||
            isSliding
        ) return

        const timer = window.setTimeout(() => {
            setIsSliding(true)
        }, SLIDE_INTERVAL - SLIDE_DURATION)

        return () => {
            window.clearTimeout(timer)
        }
    }, [
        isAutoPlaying,
        imageCount,
        currentIndex,
        isModalOpen,
        isSliding,
    ])

    // スライドアニメーション完了後の画像切り替え
    useEffect(() => {
        if (!isSliding) return

        const timer = window.setTimeout(() => {
            setCurrentIndex((prev) =>
                (prev + 1) % imageCount,
            )
            setIsSliding(false)
        }, SLIDE_DURATION)

        return () => {
            window.clearTimeout(timer)
        }
    }, [isSliding, imageCount])

    // 前の画像へ移動
    const handlePrevious = () => {
        if (imageCount <= 1) return

        setIsSliding(false)

        setCurrentIndex((prev) =>
            (prev - 1 + imageCount) % imageCount,
        )
    }

    // 次の画像へ移動
    const handleNext = () => {
        if (imageCount <= 1) return

        setIsSliding(false)

        setCurrentIndex((prev) =>
            (prev + 1) % imageCount,
        )
    }

    // 指定された画像へ移動
    const handleSelectImage = (index: number) => {
        setIsSliding(false)
        setCurrentIndex(index)
    }

    // 画像の拡大表示
    const handleOpenModal = () => {
        setIsSliding(false)
        setIsModalOpen(true)
    }

    // 拡大表示を閉じる
    const handleCloseModal = () => {
        setIsModalOpen(false)
    }

    // 画像が存在しない場合
    if (!currentImage) {
        return (
            <div className="flex aspect-video items-center
                            justify-center rounded-xl
                            bg-gray-100 text-gray-500">
                画像が登録されていません
            </div>
        )
    }

    return (
        <section
            aria-label={`${hotelName}の宿泊施設画像`}
            className="space-y-4">
            {/* メイン画像 */}
            <div className="relative overflow-hidden
                            rounded-xl bg-gray-100">
                        
                    <button
                        type="button"
                        onClick={handleOpenModal}
                        aria-label="画像を拡大表示"
                        className="relative block w-full
                                cursor-zoom-in">

                        <span className="aspect-video w-full overflow-hidden">
                            <span
                                className={`flex h-full w-full
                                            ${isSliding
                                                ? '-translate-x-full transition-transform duration-1500 ease-in-out'
                                                : 'translate-x-0 transition-none'
                                            }`}
                            >
                                {/* 現在の画像 */}
                                <img
                                    src={currentImage.image_url}
                                    alt={
                                        currentImage.caption?.trim() ||
                                        `${hotelName}の画像 ${activeIndex + 1}`
                                    }
                                    className="h-full w-full shrink-0 object-cover"
                                />

                                {/* 次の画像 */}
                                {nextImage && (
                                    <img
                                        src={nextImage.image_url}
                                        alt=""
                                        aria-hidden="true"
                                        className="h-full w-full shrink-0 object-cover"
                                    />
                                )}
                            </span>
                        </span>
                        <span className="absolute bottom-3 left-3
                                        rounded-lg bg-black/60
                                        px-3 py-1 text-xs text-white">
                            クリックで拡大
                        </span>
                    </button>

                {imageCount > 1 && (
                    <>
                        {/* 前の画像 */}
                        <button
                            type="button"
                            onClick={handlePrevious}
                            aria-label="前の画像を表示"
                            className="absolute left-3 top-1/2
                                       flex h-10 w-10
                                       -translate-y-1/2
                                       items-center justify-center
                                       rounded-full bg-black/50
                                       text-2xl text-white
                                       hover:bg-black/70"
                        >
                            ‹
                        </button>

                        {/* 次の画像 */}
                        <button
                            type="button"
                            onClick={handleNext}
                            aria-label="次の画像を表示"
                            className="absolute right-3 top-1/2
                                       flex h-10 w-10
                                       -translate-y-1/2
                                       items-center justify-center
                                       rounded-full bg-black/50
                                       text-2xl text-white
                                       hover:bg-black/70"
                        >
                            ›
                        </button>
                    </>
                )}

                {/* 画像番号 */}
                <div className="absolute bottom-3 right-3
                                rounded-lg bg-black/60
                                px-3 py-1 text-sm text-white">
                    {activeIndex + 1} / {imageCount}
                </div>
            </div>

            {/* 画像の説明文 */}
            {currentImage.caption?.trim() && (
                <p className="whitespace-pre-wrap break-words
                              text-center text-sm text-gray-600">
                    {currentImage.caption}
                </p>
            )}

            {imageCount > 1 && (
                <>
                    {/* サムネイル */}
                    <div className="flex gap-2 overflow-x-auto
                                    p-1">
                        {images.map((image, index) => (
                            <button
                                key={image.id}
                                type="button"
                                onClick={() =>
                                    handleSelectImage(index)
                                }
                                aria-label={
                                    `画像 ${index + 1}を表示`
                                }
                                aria-pressed={
                                    activeIndex === index
                                }
                                className={`w-24 shrink-0
                                            overflow-hidden
                                            rounded-lg border-2
                                            sm:w-32 ${
                                    activeIndex === index
                                        ? 'border-green-600'
                                        : 'border-transparent'
                                }`}
                            >
                                <img
                                    src={image.image_url}
                                    alt=""
                                    loading="lazy"
                                    className="aspect-video
                                               w-full object-cover"
                                />
                            </button>
                        ))}
                    </div>

                    {/* インジケーター */}
                    <div className="flex flex-wrap
                                    justify-center gap-1">
                        {images.map((image, index) => (
                            <button
                                key={image.id}
                                type="button"
                                onClick={() =>
                                    handleSelectImage(index)
                                }
                                aria-label={
                                    `画像 ${index + 1}を表示`
                                }
                                aria-pressed={
                                    activeIndex === index
                                }
                                className="flex h-7 w-7
                                           items-center
                                           justify-center"
                            >
                                <span
                                    className={`h-2.5 w-2.5
                                                rounded-full ${
                                        activeIndex === index
                                            ? 'bg-green-600'
                                            : 'bg-gray-300'
                                    }`}
                                />
                            </button>
                        ))}
                    </div>

                </>
            )}
            {/* 画像拡大モーダル */}
            {isModalOpen && (
                <HotelImageModal
                    image={currentImage}
                    hotelName={hotelName}
                    imageNumber={activeIndex + 1}
                    imageCount={imageCount}
                    onClose={handleCloseModal}
                />
            )}
        </section>
    )
}

export default HotelImageGallery