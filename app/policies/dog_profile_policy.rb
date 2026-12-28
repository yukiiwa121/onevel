# frozen_string_literal: true

class DogProfilePolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    owner?
  end

  def create?
    owner?
  end

  def update?
    owner?
  end

  def destroy?
    owner?
  end

  def photo?
    owner?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user&.role_member?
        scope.where(user_id: user.id)
      else
        scope.none
      end
    end
  end

  private

  def member?
    user&.role_member? == true
  end

  def owner?
    member? && record.user_id == user.id
  end
end
