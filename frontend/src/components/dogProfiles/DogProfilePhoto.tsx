import { useState } from 'react'

type DogProfilePhotoProps = {
    name: string
    photoUrl: string | null
    className?: string
}

const DEFAULT_PHOTO_URL = '/images/onevel-icon.webp'

function DogProfilePhoto({
    name,
    photoUrl,
    className = '',
}: DogProfilePhotoProps) {
    const [failedPhotoUrl, setFailedPhotoUrl] =
        useState<string | null>(null)

    const canShowPhoto =
        Boolean(photoUrl) &&
        failedPhotoUrl !== photoUrl

    return (
        <div
            className={`relative flex shrink-0
                        items-center justify-center
                        overflow-hidden bg-green-50
                        ${className}`}
        >
            {canShowPhoto && photoUrl ? (
                <img
                    src={photoUrl}
                    alt={`${name}の写真`}
                    onError={() =>
                        setFailedPhotoUrl(photoUrl)
                    }
                    className="h-full w-full object-cover"
                />
            ) : (
                <img
                    src={DEFAULT_PHOTO_URL}
                    alt="OneVelのデフォルト画像"
                    className="h-4/5 w-4/5 object-contain"
                />
            )}
        </div>
    )
}

export default DogProfilePhoto