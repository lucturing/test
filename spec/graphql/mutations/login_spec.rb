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

  context 'with a pfm user but no wasabi user' do
    let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
    let(:ctx) { { } }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'invalid password' do
      it 'should not return an auth token' do
        resp = subject.resolve(email: pfm_user.email, password: 'bogus')
        expect(resp[:token]).to eq nil
      end
    end

    context 'valid password' do
      it 'should return an auth token with the encoded pfm user id but a null user' do
        resp = subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
        expect(resp[:token]).to_not eq nil
        verify = AuthToken.verify(resp[:token])
        expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
        expect(resp[:user]).to eq nil
        expect(resp[:errors]).to eq([
          {
            path: ['attributes', 'user'],
            message: 'needs to sign up'
          }
        ])
      end
    end
  end
end
