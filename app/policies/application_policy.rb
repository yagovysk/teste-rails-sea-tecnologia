class ApplicationPolicy
  attr_reader :user, :record

  class Scope
    attr_reader :user, :scope

    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      scope.none
    end

    private

    def admin?
      user&.admin?
    end

    def agent?
      user&.agent?
    end

    def customer?
      user&.customer?
    end
  end

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def update?
    false
  end

  def destroy?
    false
  end

  private

  def admin?
    user&.admin?
  end

  def agent?
    user&.agent?
  end

  def customer?
    user&.customer?
  end
end
