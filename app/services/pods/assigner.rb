module Pods
  class Assigner
    attr_reader :account, :pod, :create_pod_fallback

    def initialize(account:, create_pod_fallback: false)
      @account = account
      @create_pod_fallback = create_pod_fallback
    end

    def process
      return false if account.pod
      @pod =
        if existing_accounts_for_owners.empty? || net_new_owner?
          # if this is the first for all owners on the account
          # instant new pod
          # If an account owner is a new owner to Zeta, new pod
          Pod.create
        else
          best_existing_pod
        end

      if create_pod_fallback
        @pod = Pod.create
      else
        unless pod
          ErrorLog.create(
            location: "#{self.class}#process",
            message: 'Pod could not be created or assigned',
            data: {
              account_id: account.id
            }
          )
        end
      end
      account.update(pod: pod)
    end

    private

    # if any of the owners on this account have no other accounts
    # then there is a new owner in Zeta.
    def net_new_owner?
      account
        .owners
        .map { |owner| owner.accounts.where.not(id: account.id).empty? }
        .include?(true)
    end

    def existing_accounts_for_owners
      @existing_accounts_for_owners =
        Account.where(
          id:
            account
              .owners
              .map do |owner|
                owner.accounts.where.not(id: account.id).map(&:id)
              end
              .flatten
              .compact
              .uniq
        )
    end

    def best_existing_pod
      # best pod is one where account owners are the only owners on a matching pod,
      # sorted by creation order - oldest wins
      if full_owner_pods.present?
        return full_owner_pods.sort_by(&:created_at).first
      end

      # if there are pods where this account's owners are already on the pod,
      # but there may be other people present
      if all_owners_included_pods.present?
        return all_owners_included_pods.sort_by(&:created_at).first
      end

      # if there are no matching pods previously, then we select the oldest
      existing_pods.sort_by(&:created_at).first
    end

    # all pods that owners on this account are members in.
    def existing_pods
      @existing_pods ||=
        Pod.where(
          id: account.owners.map(&:accounts).flatten.map(&:pod_id).compact.uniq
        )
    end

    # pods where the owners of this account are the only owners on the pod
    def full_owner_pods
      @full_owner_pods ||=
        existing_pods.select do |pod|
          pod.account_owners.length == account.user_ids.length &&
            pod.account_owners.map(&:id).map(&:to_i) -
              account.user_ids.map(&:to_i) == []
        end
    end

    # pods where the account owners are in the pod account owners, even
    # if there are other users in there too
    def all_owners_included_pods
      @all_owners_included_pods ||=
        existing_pods.select do |pod|
          pod
            .account_owners
            .map(&:id)
            .map(&:to_i)
            .all? { |e| account.user_ids.map(&:to_i).include?(e) }
        end
    end
  end
end
