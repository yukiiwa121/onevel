import DetailSection from './DetailSection'
import DetailItem from './DetailItem'
import type { PublicHotelDetail } from '../../../types/hotel'

type RoomPriceSectionProps = {
    hotel: PublicHotelDetail
}

function RoomPriceSection({
    hotel,
}: RoomPriceSectionProps) {
    return (
        <DetailSection
            id="room-price"
            title="客室と料金"
        >
            <dl>
                <DetailItem
                    label="宿泊料金"
                    value={hotel.price_summary}
                />

                <DetailItem
                    label="愛犬の追加料金"
                    value={hotel.dog_additional_fee}
                />

                <div className="grid grid-cols-1 gap-x-6
                                sm:grid-cols-2">
                    <DetailItem
                        label="チェックイン"
                        value={hotel.check_in}
                    />

                    <DetailItem
                        label="チェックアウト"
                        value={hotel.check_out}
                    />
                </div>
            </dl>
        </DetailSection>
    )
}

export default RoomPriceSection