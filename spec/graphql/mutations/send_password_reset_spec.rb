require 'rails_helper'

describe Mutations::SendPasswordReset do
  let!(:user) { create(:user, identity_id: SecureRandom.uuid) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'always returns a response of ok' do
      expect(subject.resolve(email: '')).to eq OpenStruct.new(
           ok: true,
           login_unlocks_at: nil,
           universal_id: nil
         )
      expect(subject.resolve(email: user.email)).to eq OpenStruct.new(
           ok: true,
           login_unlocks_at: nil,
           universal_id: user.identity_id
         )
    end

    it 'returns an error if no email address is provided' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    it 'expects an email address' do
      expect { subject.resolve(email: user.email) }.to_not raise_error
    end

    context 'no matching wasabi user' do
      before { user.destroy! }

      it 'is ok' do
        expect(subject.resolve(email: user.email)).to eq(
          OpenStruct.new(ok: true, login_unlocks_at: nil, universal_id: nil)
        )
      end
    end

    context 'login locked for wasabi user' do
      let(:nowish) { Time.current.beginning_of_minute }
      let!(:user) { create(:user, login_locked_at: nowish) }

      before { Timecop.freeze(nowish) }
      after { Timecop.return }

      it 'is NOT ok' do
        expect(subject.resolve(email: user.email)).to eq(
          OpenStruct.new(
            ok: false,
            login_unlocks_at: nowish + 30.minutes,
            universal_id: nil
          )
        )
      end

      it 'does not email the user' do
        expect(UserMailer).to_not receive(:reset_password)
        subject.resolve(email: user.email)
      end
    end
  end
end
