import type { HotelFormData } from '../../../types/hotel'
import HotelTextField from './HotelTextField'

type DogStaySectionProps = {
    formData: HotelFormData
    onChange: (
        field: 'dog_stay_conditions',
        value: string,
    ) => void
}

function DogStaySection({
    formData,
    onChange,
}: DogStaySectionProps) {
    return (
        <section
            aria-labelledby="dog-stay-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="dog-stay-heading"
                className="mb-6 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                愛犬の宿泊条件
            </h2>

            <HotelTextField
                id="hotel-dog-stay-conditions"
                label="犬の宿泊条件"
                value={formData.dog_stay_conditions}
                onChange={(value) =>
                    onChange('dog_stay_conditions', value)
                }
                placeholder="ワクチン接種証明書の提出、犬同伴可能エリア、客室内でのルールなど"
                multiline
                rows={6}
            />

        </section>
    )
}

export default DogStaySection