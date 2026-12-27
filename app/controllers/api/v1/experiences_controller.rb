
class Api::V1::ExperiencesController < ApplicationController
    def index
        experiences = Experience.order(:id)

        hotel_counts = HotelExperience
            .joins(:hotel)
            .merge(Hotel.published)
            .group(:experience_id)
            .count

        render json: {
            experiences: experiences.map do |experience|
                experience.as_json(
                    only: [ :id, :name, :slug ]
                ).merge(
                    hotel_count: hotel_counts.fetch(experience.id, 0)
                )
            end
        }, status: :ok
    end
end
