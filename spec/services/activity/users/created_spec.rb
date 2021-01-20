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
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
