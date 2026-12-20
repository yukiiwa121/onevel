class Api::V1::ExperiencesController < ApplicationController
    def index
        experiences = Experience.order(:id)

        render json: {
            experiences: experiences.as_json(
                only: [ :id, :name, :slug ])
            }, status: :ok
    end
end
