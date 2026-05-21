class CommentPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      return scope.all if admin? || agent?
      return scope.joins(:ticket).where(tickets: { customer_id: user.id }, internal: false) if customer?

      scope.none
    end
  end

  def show?
    return true if admin? || agent?

    customer_visible?
  end

  def create?
    return true if admin? || agent?

    customer? && customer_ticket? && !record.internal?
  end

  def update?
    admin? || agent?
  end

  def destroy?
    admin?
  end

  private

  def customer_visible?
    customer_ticket? && !record.internal?
  end

  def customer_ticket?
    user && record.ticket&.customer_id == user.id
  end
end
