class BackfillCardsPlusFeatureOnSubscribers < ActiveRecord::Migration[7.0]
  def change
    Subscription.active.map do |s|
      Subscriptions::ZetaPlusFeatureManager.new(subscription: s).enable
    end
  end
end
