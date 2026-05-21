module Authorization
  class NotAuthorizedError < StandardError; end

  def authorize!(record, query = nil)
    query ||= "#{action_name}?"
    allowed = policy_for(record).public_send(query)

    raise NotAuthorizedError, "Not allowed to #{query} #{record.class.name}" unless allowed

    true
  end

  def policy_scope(scope)
    policy_class = policy_class_for(scope)
    policy_class::Scope.new(current_actor, scope).resolve
  end

  private

  def policy_for(record)
    policy_class_for(record).new(current_actor, record)
  end

  def policy_class_for(record_or_class)
    klass =
      if record_or_class.is_a?(Class)
        record_or_class
      elsif record_or_class.respond_to?(:klass)
        record_or_class.klass
      elsif record_or_class.respond_to?(:model)
        record_or_class.model
      else
        record_or_class.class
      end

    "#{klass.name}Policy".constantize
  end

  def current_actor
    return current_user if respond_to?(:current_user, true)

    nil
  end
end
