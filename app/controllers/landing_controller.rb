class LandingController < ApplicationController
  def index
    return redirect_to authenticated_root_path if user_signed_in?

    render :index
  end
end
