import DetailSection from './DetailSection'
import DetailItem from './DetailItem'
import type { PublicHotelDetail } from '../../../types/hotel'

type FacilitiesSectionProps = {
    hotel: PublicHotelDetail
}

function FacilitiesSection({
    hotel,
}: FacilitiesSectionProps) {
    return (
        <DetailSection
            id="facilities"
            title="設備・アメニティ"
        >
            <div className="space-y-6">

                {/* 愛犬用設備・アメニティ */}
                <div>
                    <h3 className="mb-3 font-bold text-green-800">
                        愛犬用設備・アメニティ
                    </h3>

                    <dl>
                        <DetailItem
                            label="愛犬用設備"
                            value={hotel.dog_facilities}
                        />

                        <DetailItem
                            label="愛犬用アメニティ"
                            value={hotel.dog_amenities}
                        />
                    </dl>
                </div>

                {/* 人用設備・アメニティ */}
                <div className="border-t border-gray-200 pt-6">
                    <h3 className="mb-3 font-bold text-green-800">
                        人用設備・アメニティ
                    </h3>

                    <dl>
                        <DetailItem
                            label="人用設備"
                            value={hotel.facilities}
                        />

                        <DetailItem
                            label="人用アメニティ"
                            value={hotel.amenities}
                        />
                    </dl>
                </div>
            </div>
        </DetailSection>
    )
}

export default FacilitiesSection