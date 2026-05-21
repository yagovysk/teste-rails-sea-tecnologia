class UsersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user, only: %i[show update destroy]

  def index
    authorize!(User, :index?)
    users = policy_scope(User).order(:id)

    render json: users.as_json(only: %i[id name username email role created_at updated_at])
  end

  def show
    authorize!(@user, :show?)
    render json: @user.as_json(only: %i[id name username email role created_at updated_at])
  end

  def create
    authorize!(User, :create?)
    user = User.new(user_params)
    assign_role_if_present(user)

    if user.save
      render json: user.as_json(only: %i[id name username email role]), status: :created
    else
      render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if role_change?
      authorize!(@user, :change_role?)
    else
      authorize!(@user, :update?)
    end

    if @user.update(user_params)
      assign_role_if_present(@user)
      @user.save! if @user.changed?
      render json: @user.as_json(only: %i[id name username email role])
    else
      render json: { errors: @user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    authorize!(@user, :destroy?)
    @user.destroy!
    head :no_content
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    params.require(:user).permit(:name, :username, :email, :password, :password_confirmation)
  end

  def role_change?
    params[:user].is_a?(ActionController::Parameters) && params[:user].key?(:role)
  end

  def assign_role_if_present(user)
    role_param = params.dig(:user, :role)
    return if role_param.blank?

    normalized_role = role_param.to_s
    return unless User.roles.key?(normalized_role)

    user.role = normalized_role
  end
end
