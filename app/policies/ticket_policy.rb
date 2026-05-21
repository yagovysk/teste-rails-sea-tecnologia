class TicketPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      return scope.all if admin? || agent?
      return scope.where(customer_id: user.id) if customer?

      scope.none
    end
  end

  def index?
    user.present?
  end

  def show?
    return true if admin? || agent?

    customer? && owns_ticket?
  end

  def create?
    customer? || agent? || admin?
  end

  def update?
    return true if admin? || agent?

    customer? && owns_ticket? && !record.closed?
  end

  def assign?
    admin? || agent?
  end

  def change_status?
    return true if admin? || agent?

    customer? && owns_ticket? && record.resolved?
  end

  def close?
    return true if admin? || agent?

    customer? && owns_ticket? && record.resolved?
  end

  def destroy?
    admin?
  end

  def view_internal_comments?
    admin? || agent?
  end

  private

  def owns_ticket?
    user && record.customer_id == user.id
  end
end
