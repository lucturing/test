Rails.application.reloader.to_prepare do
  Notifications::GraphqlSubscriptions.init
end
