Rails
  .application
  .reloader
  .to_prepare do
    Notifications::GraphqlSubscriptions.init
    Notifications::Onboarding.init
    Notifications::FraudScoring.init
  end
