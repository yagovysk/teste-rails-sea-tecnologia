class UserPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      return scope.all if admin?
      return scope.where(id: user.id) if user

      scope.none
    end
  end

  def index?
    admin?
  end

  def show?
    admin? || same_user?
  end

  def create?
    admin?
  end

  def update?
    admin? || same_user?
  end

  def destroy?
    admin?
  end

  def change_role?
    admin?
  end

  private

  def same_user?
    user && record.id == user.id
  end
end
