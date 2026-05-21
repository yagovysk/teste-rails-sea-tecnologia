module Admin
  class CustomersController < ApplicationController
    before_action :authenticate_user!
    before_action :ensure_admin!
    before_action :set_customer, only: %i[show edit update destroy]

    def index
      authorize!(User, :index?)
      @query = params[:q].to_s.strip
      @customers = policy_scope(User).where(role: :customer).order(:id)
      @customers = @customers.where("name ILIKE :q OR email ILIKE :q", q: "%#{@query}%") if @query.present?
    end

    def show
      authorize!(@customer, :show?)
    end

    def new
      @customer = User.new(role: :customer)
      authorize!(User, :create?)
    end

    def create
      authorize!(User, :create?)
      @customer = User.new(customer_params.merge(role: :customer))

      if @customer.save
        redirect_to admin_customer_path(@customer), notice: "Customer criado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      authorize!(@customer, :update?)
    end

    def update
      authorize!(@customer, :update?)

      params_to_update = customer_params
      if params_to_update[:password].blank?
        params_to_update = params_to_update.except(:password, :password_confirmation)
      end

      if params_to_update[:email].present? && params_to_update[:email] != @customer.email
        @customer.skip_reconfirmation!
      end

      if @customer.update(params_to_update)
        redirect_to admin_customer_path(@customer), notice: "Customer atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      authorize!(@customer, :destroy?)
      @customer.destroy!
      redirect_to admin_customers_path, notice: "Customer removido com sucesso."
    end

    private

    def set_customer
      @customer = policy_scope(User).where(role: :customer).find(params[:id])
    end

    def customer_params
      params.require(:user).permit(:name, :username, :email, :password, :password_confirmation)
    end

    def ensure_admin!
      head :forbidden unless current_user&.admin?
    end
  end
end
