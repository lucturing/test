# require './config/routes/admin_routes'
# require './config/routes/api_routes'
# require './config/routes/debugging_routes'

Rails.application.routes.draw do
  devise_for :admins, path: 'admins'
  extend AdminRoutes
  extend ApiRoutes
  extend DebuggingRoutes

  get '/ping' => 'application#ping'
  get '/messages' => redirect('https://card.askzeta.com/messages')
  get '/files/statement' => 'files#statement'

  root to: 'application#index'
end
