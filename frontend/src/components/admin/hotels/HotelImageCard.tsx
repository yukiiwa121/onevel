import { useEffect, useRef } from 'react'
import type {
    HotelImageItem,
} from '../../../types/hotel'
import type { Experience } from '../../../types/master'

type HotelImageCardProps = {
    hotelImage: HotelImageItem
    experiences: Experience[]
    index: number
    totalImages: number
    onChange: (
        clientId: string,
        changes: Partial<
            Pick<
                HotelImageItem,
                'experience_id' | 'caption'
            >
        >,
    ) => void
    onPrimaryChange: (
        clientId: string,
        checked: boolean,
    ) => void
    onRemove: (clientId: string) => void
    onMove: (
        clientId: string,
        direction: -1 | 1,
    ) => void
}

const inputClassName =
    'w-full rounded-lg border border-gray-300 ' +
    'bg-white px-4 py-3 text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600'

const labelClassName =
    'mb-2 block text-sm font-medium text-gray-700'

function HotelImageCard({
    hotelImage,
    experiences,
    index,
    totalImages,
    onChange,
    onPrimaryChange,
    onRemove,
    onMove,
}: HotelImageCardProps) {
    const imageRef = useRef<HTMLImageElement>(null)

    const imageFile =
        hotelImage.kind === 'new'
            ? hotelImage.image
            : null

    const existingImageUrl =
        hotelImage.kind === 'existing'
            ? hotelImage.image_url
            : null

    // プレビュー用URLの設定・解放
    useEffect(() => {
        const imageElement = imageRef.current

        if (!imageElement) return

        // 登録済み画像
        if (existingImageUrl !== null) {
            imageElement.src = existingImageUrl

            return () => {
                imageElement.removeAttribute('src')
            }
        }

        // 新規追加画像
        if (imageFile === null) return

        const objectUrl = URL.createObjectURL(imageFile)

        imageElement.src = objectUrl

        return () => {
            imageElement.removeAttribute('src')
            URL.revokeObjectURL(objectUrl)
        }
    }, [imageFile, existingImageUrl])

    const clientId = hotelImage.client_id

    return (
        <div 
             id={`hotel-image-card-${clientId}`}
             tabIndex={-1}
             className="rounded-lg border
                        border-gray-200 p-4">

            {/* 画像番号・削除ボタン */}
            <div className="mb-4 flex flex-wrap
                            items-center justify-between gap-2">

                <div className="flex flex-wrap
                                items-center gap-2">

                    <h3 className="font-bold text-green-800">
                        画像 {index + 1}
                    </h3>

                    {hotelImage.is_primary && (
                        <span className="rounded-full
                                         bg-green-100 px-3 py-1
                                         text-xs font-medium
                                         text-green-800">
                            メイン画像
                        </span>
                    )}

                </div>

                <button
                    type="button"
                    onClick={() => onRemove(clientId)}
                    aria-label={`画像 ${index + 1}を削除`}
                    className="rounded-md px-3 py-2
                               text-sm text-red-600
                               hover:bg-red-50">
                    削除
                </button>

            </div>

            {/* 画像プレビュー */}
            <div className="mb-4 overflow-hidden
                            rounded-lg bg-gray-100">

                    <img
                        ref={imageRef}
                        alt={`登録画像 ${index + 1}`}
                        className="aspect-video w-full
                                   object-contain"
                    />

            </div>
            {/* ファイル情報 */}
            <div className="mb-4 break-all
                            text-xs text-gray-500">

                {hotelImage.kind === 'existing' ? (
                    <p>登録済み画像</p>
                ) : (
                    <>
                        <p>{hotelImage.image.name}</p>

                        <p>
                            {(hotelImage.image.size / 1024).toFixed(1)}
                            {' KB'}
                        </p>
                    </>
                )}

            </div>

            <div className="space-y-4">

                {/* メイン画像 */}
                <label className="flex cursor-pointer
                                  items-center gap-3">

                    <input
                        id={`image-primary-${clientId}`}
                        type="checkbox"
                        checked={hotelImage.is_primary}
                        onChange={(event) =>
                            onPrimaryChange(
                                clientId,
                                event.target.checked,
                            )
                        }
                        className="h-5 w-5 shrink-0
                                   cursor-pointer
                                   accent-green-600 scheme-light"
                    />

                    <span className="text-sm font-medium
                                     text-gray-700">
                        メイン画像に設定する
                    </span>

                </label>

                {/* 関連カテゴリー */}
                <div>
                    <label
                        htmlFor={`image-experience-${clientId}`}
                        className={labelClassName}>
                        関連する体験カテゴリー（任意）
                    </label>

                    <select
                        id={`image-experience-${clientId}`}
                        value={hotelImage.experience_id}
                        onChange={(event) =>
                            onChange(clientId, {
                                experience_id: event.target.value,
                            })
                        }
                        className={inputClassName}>

                        <option value="">
                            関連カテゴリーなし
                        </option>

                        {experiences.map((experience) => (
                            <option
                                key={experience.id}
                                value={experience.id}>
                                {experience.name}
                            </option>
                        ))}

                    </select>
                </div>

                {/* 画像の説明文 */}
                <div>
                    <label
                        htmlFor={`image-caption-${clientId}`}
                        className={labelClassName}>
                        画像の説明文（任意）
                    </label>

                    <textarea
                        id={`image-caption-${clientId}`}
                        rows={3}
                        value={hotelImage.caption}
                        onChange={(event) =>
                            onChange(clientId, {
                                caption: event.target.value,
                            })
                        }
                        placeholder="画像の内容や設備の特徴など"
                        className={inputClassName}
                    />
                </div>

                {/* 表示順 */}
                <div className="flex flex-wrap items-center
                                justify-between gap-2">

                    <span className="text-sm text-gray-500">
                        表示順：{hotelImage.sort_order}
                    </span>

                    <div className="flex gap-2">

                        <button
                            type="button"
                            disabled={index === 0}
                            onClick={() =>
                                onMove(clientId, -1)
                            }
                            aria-label={`画像 ${index + 1}を上へ移動`}
                            className="rounded-md border
                                       border-gray-300 px-3 py-2
                                       text-sm text-gray-700
                                       hover:bg-green-50
                                       disabled:cursor-not-allowed
                                       disabled:opacity-40">
                            ↑ 上へ
                        </button>

                        <button
                            type="button"
                            disabled={index === totalImages - 1}
                            onClick={() =>
                                onMove(clientId, 1)
                            }
                            aria-label={`画像 ${index + 1}を下へ移動`}
                            className="rounded-md border
                                       border-gray-300 px-3 py-2
                                       text-sm text-gray-700
                                       hover:bg-green-50
                                       disabled:cursor-not-allowed
                                       disabled:opacity-40">
                            ↓ 下へ
                        </button>

                    </div>
                </div>

            </div>
        </div>
    )
}

export default HotelImageCard