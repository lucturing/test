require 'rails_helper'

describe Mutations::Login do
  context 'with a pfm user and a wasabi user' do
    let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
    let!(:user) { create(:user, pfm_user: pfm_user) }
    let(:ctx) { {} }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'valid password' do
      it 'should return an auth token with the encoded pfm user id' do
        resp = subject.resolve(email: user.email, password: 'P@ssw0rd')
        expect(resp[:token]).to_not eq nil
        verify = AuthToken.verify(resp[:token])
        expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
      end
    end

    context 'invalid password' do
      it 'should not return an auth token' do
        resp = subject.resolve(email: user.email, password: 'bogus')
        expect(resp[:token]).to eq nil
      end
    end
  end

  context 'with a pfm user but no local user' do
    let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
    let(:ctx) { {} }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'and an invalid password' do
      it 'should not return an auth token' do
        resp = subject.resolve(email: pfm_user.email, password: 'bogus')
        expect(resp[:token]).to eq nil
      end
    end

    context 'with a valid password' do
      context 'and not betalisted' do
        it 'returns the expected response' do
          resp = subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
          expect(resp[:token]).to eq nil
          expect(resp[:user]).to eq nil
          expect(resp[:errors]).to eq(
            [
              {
                path: %w[attributes email], message: 'Must be on the beta list'
              }
            ]
          )
          expect(resp[:new_user]).to eq true
          expect(resp[:needs_beta_listed]).to eq true
        end
      end

      context 'and betalisted' do
        before do
          BetaEmail.create(
            email: pfm_user.email, creator: create(:system_account_admin)
          )
        end

        it 'should return an auth token with the and a new user' do
          resp = subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
          expect(resp[:token]).to_not eq nil
          verify = AuthToken.verify(resp[:token])
          expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
          expect(resp[:user]).to_not eq nil
          expect(resp[:errors]).to eq([])
          expect(resp[:new_user]).to eq true
          expect(resp[:needs_beta_listed]).to eq false
        end
      end
    end
  end
end
