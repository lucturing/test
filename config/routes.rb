require './config/routes/admin_routes'
require './config/routes/api_routes'
require './config/routes/debugging_routes'

Rails.application.routes.draw do
  get '/appstore', to: "application#app_store"

  devise_for :admins, path: 'admins'
  extend AdminRoutes
  extend ApiRoutes
  extend DebuggingRoutes

  root to: 'application#index'
end
