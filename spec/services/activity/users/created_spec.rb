require 'rails_helper'

RSpec.describe Activity::Users::Created do
  let(:user) { create(:user) }
  let(:event) { ActivityEvent.new(user: user.reload, event: 'user_created') }
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it "creates the user's base profile if the user doesnt have one" do
      user.profile.destroy
      expect(user).to receive(:create_profile)
      subject.process
    end

    it 'doesnt create a duplicate profile if the user has one' do
      expect(user.profile).to be_present
      expect(user).to_not receive(:create_profile)
      subject.process
    end

    it 'creates an alert for the user if they dont have a matching one' do
      user.alerts.destroy_all
      expect(user.alerts.count).to eq 0
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'Fund your account'
      expect(alert.subtitle).to eq 'Add 💰 to your account to get started.'
      expect(alert.event).to eq Activity::Users::Created::FUNDING_ALERT_EVENT
    end

    it 'doesnt create a funding alert if the user already has been alerted' do
      expect(
        Alert.exists?(
          user_id: user.id, event: Activity::Users::Created::FUNDING_ALERT_EVENT
        )
      ).to eq true
      expect { subject.process }.to_not change(Alert, :count)
    end

    it 'sends the user verification mailer' do
      mail_obj = UserMailer.verify(user: user)
      expect(mail_obj).to receive(:deliver)
      expect(UserMailer).to receive(:verify).with(
        user: user
      ).and_return mail_obj
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
