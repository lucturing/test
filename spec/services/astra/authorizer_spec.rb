require 'rails_helper'

RSpec.describe Astra::Authorizer, :include_vault_client do
  let!(:user) { create :user, :with_profile }
  subject { described_class.new(user:) }

  describe '#authorize' do
    context 'when user has not registered intent' do
      it 'registers intent' do
        expect { subject.authorize }.to change {
          user.reload.astra_user_intent_id
        }.from(nil)
      end

      it 'authorizes the intent' do
        expect { subject.authorize }
          .to(
            change do
              user.reload.astra_user_intent_status
            end
          .from(nil)
          .to('approved')
          )
      end

      it 'obtains an access token' do
        binding.pry
        expect { subject.authorize }.to change {
          user.reload.astra_access_token
        }.from(nil)
      end
    end
  end
end
