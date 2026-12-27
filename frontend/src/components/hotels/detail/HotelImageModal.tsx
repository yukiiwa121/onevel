import { useEffect, useRef } from 'react'
import type { HotelImageDetail } from '../../../types/hotel'

type HotelImageModalProps = {
    image: HotelImageDetail
    hotelName: string
    imageNumber: number
    imageCount: number
    onClose: () => void
}

function HotelImageModal({
    image,
    hotelName,
    imageNumber,
    imageCount,
    onClose,
}: HotelImageModalProps) {
    const dialogRef = useRef<HTMLDialogElement>(null)

    // モーダルの表示・背景スクロールの停止
    useEffect(() => {
        const dialog = dialogRef.current

        if (!dialog) return

        const originalOverflow =
            document.body.style.overflow

        dialog.showModal()

        document.body.style.overflow = 'hidden'

        return () => {
            if (dialog.open) {
                dialog.close()
            }

            document.body.style.overflow =
                originalOverflow
        }
    }, [])

    return (
        <dialog
            ref={dialogRef}
            aria-label={`${hotelName}の拡大画像`}
            onCancel={(event) => {
                event.preventDefault()
                onClose()
            }}
            onClick={(event) => {
                if (event.target === event.currentTarget) {
                    onClose()
                }
            }}
            className="fixed inset-0 m-0 h-dvh w-full
                       max-h-none max-w-none
                       bg-black/90 p-4 text-white
                       backdrop:bg-black/80"
        >
            {/* 画像番号 */}
            <div className="absolute left-4 top-4
                            text-sm">
                {imageNumber} / {imageCount}
            </div>

            {/* 閉じるボタン */}
            <button
                type="button"
                onClick={onClose}
                aria-label="拡大画像を閉じる"
                className="absolute right-4 top-4 z-10
                           flex h-10 w-10 items-center
                           justify-center rounded-full
                           bg-white/20 text-2xl
                           hover:bg-white/30"
            >
                ×
            </button>

            {/* 拡大画像 */}
            <div
                className="pointer-events-none flex
                           h-full flex-col items-center
                           justify-center gap-4 py-12"
            >
                <img
                    src={image.image_url}
                    alt={
                        image.caption?.trim() ||
                        `${hotelName}の画像 ${imageNumber}`
                    }
                    className="pointer-events-auto
                               min-h-0 max-h-full
                               max-w-full object-contain"
                />

                {/* 画像の説明文 */}
                {image.caption?.trim() && (
                    <p className="pointer-events-auto
                                  max-h-[20dvh]
                                  max-w-3xl overflow-y-auto
                                  whitespace-pre-wrap
                                  break-words text-center
                                  text-sm text-white">
                        {image.caption}
                    </p>
                )}
            </div>
        </dialog>
    )
}

export default HotelImageModal