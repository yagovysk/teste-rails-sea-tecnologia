require "test_helper"

class CommentPolicyTest < ActiveSupport::TestCase
  def setup
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @admin = User.create!(name: "Admin", email: "admin_policy@example.com", role: :admin, password: "Password123!", password_confirmation: "Password123!")
    @agent = User.create!(name: "Agent", email: "agent_policy@example.com", role: :agent, password: "Password123!", password_confirmation: "Password123!")
    @customer = User.create!(name: "Customer", email: "customer_policy@example.com", role: :customer, password: "Password123!", password_confirmation: "Password123!")
    @other_customer = User.create!(name: "Other", email: "other_policy@example.com", role: :customer, password: "Password123!", password_confirmation: "Password123!")

    @ticket = Ticket.create!(
      title: "Falha no login",
      description: "Nao entra na conta",
      priority: :medium,
      status: :open,
      customer: @customer
    )

    @public_comment = Comment.create!(body: "Estamos analisando", internal: false, ticket: @ticket, author: @agent)
    @internal_comment = Comment.create!(body: "Investigar token", internal: true, ticket: @ticket, author: @agent)
  end

  test "customer scope includes only public comments from own tickets" do
    other_ticket = Ticket.create!(
      title: "Outro",
      description: "Outro",
      priority: :low,
      status: :open,
      customer: @other_customer
    )
    Comment.create!(body: "publico", internal: false, ticket: other_ticket, author: @agent)

    scoped_ids = CommentPolicy::Scope.new(@customer, Comment.all).resolve.pluck(:id)

    assert_includes scoped_ids, @public_comment.id
    assert_not_includes scoped_ids, @internal_comment.id
  end

  test "customer cannot see internal comment" do
    policy = CommentPolicy.new(@customer, @internal_comment)

    assert_not policy.show?
  end

  test "customer can see public comment in own ticket" do
    policy = CommentPolicy.new(@customer, @public_comment)

    assert policy.show?
  end

  test "customer cannot create internal comment" do
    new_comment = Comment.new(body: "nota", internal: true, ticket: @ticket, author: @customer)
    policy = CommentPolicy.new(@customer, new_comment)

    assert_not policy.create?
  end

  test "agent can create internal comment" do
    new_comment = Comment.new(body: "nota interna", internal: true, ticket: @ticket, author: @agent)
    policy = CommentPolicy.new(@agent, new_comment)

    assert policy.create?
  end
end
