require "test_helper"

class UserPolicyTest < ActiveSupport::TestCase
  def setup
    User.delete_all

    @admin = User.create!(name: "Admin", email: "admin_user_policy@example.com", role: :admin, password: "Password123!", password_confirmation: "Password123!")
    @agent = User.create!(name: "Agent", email: "agent_user_policy@example.com", role: :agent, password: "Password123!", password_confirmation: "Password123!")
    @customer = User.create!(name: "Customer", email: "customer_user_policy@example.com", role: :customer, password: "Password123!", password_confirmation: "Password123!")
  end

  test "only admin can list users" do
    assert UserPolicy.new(@admin, User).index?
    assert_not UserPolicy.new(@agent, User).index?
    assert_not UserPolicy.new(@customer, User).index?
  end

  test "agent can update own profile but not others" do
    assert UserPolicy.new(@agent, @agent).update?
    assert_not UserPolicy.new(@agent, @customer).update?
  end

  test "only admin can change roles" do
    assert UserPolicy.new(@admin, @customer).change_role?
    assert_not UserPolicy.new(@agent, @customer).change_role?
    assert_not UserPolicy.new(@customer, @customer).change_role?
  end
end
