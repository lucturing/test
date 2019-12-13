Rails.application.routes.draw do
  devise_for :admins, path: 'admins'
  extend AdminRoutes

  root to: 'application#index'
end
