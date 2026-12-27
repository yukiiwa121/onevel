import { getSafeExternalUrl } from '../../../utils/externalUrl'

type HotelReservationButtonProps = {
    reservationUrl: string | null
}

function HotelReservationButton({
    reservationUrl,
}: HotelReservationButtonProps) {
    const safeUrl = getSafeExternalUrl(reservationUrl)

    // 有効な予約URLがない場合は表示しない
    if (!safeUrl) {
        return null
    }

    return (
        <a
            href={safeUrl}
            target="_blank"
            rel="noopener noreferrer"
            aria-label="宿を予約する（別タブで開きます）"
            className="fixed bottom-4 right-4 z-30
                       flex items-center justify-center gap-2
                       rounded-xl bg-green-700
                       px-6 py-4 font-bold text-white
                       shadow-lg hover:bg-green-800
                       focus-visible:outline-2
                       focus-visible:outline-offset-2
                       focus-visible:outline-green-700
                       sm:bottom-6 sm:right-6
                       sm:px-8"
        >
            宿を予約する
            <span aria-hidden="true">↗</span>
        </a>
    )
}

export default HotelReservationButton