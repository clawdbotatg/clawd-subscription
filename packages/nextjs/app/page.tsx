"use client";

import { useState } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const SUB_ADDRESS = "0x0FC1ba72F1406314845d61E1bA5075e950288e62";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();

  const { data: totalPayments } = useScaffoldReadContract({ contractName: "CLAWDSubscription", functionName: "totalPayments" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDSubscription", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, SUB_ADDRESS] });

  const { writeContractAsync: writeSub } = useScaffoldWriteContract("CLAWDSubscription");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const { data: planEvents } = useScaffoldEventHistory({
    contractName: "CLAWDSubscription", eventName: "PlanCreated", fromBlock: 0n, watch: true,
  });

  const needsApproval = !allowance || allowance < parseUnits("100000", 18);

  const planList = (planEvents || []).map(e => ({
    id: Number((e.args as any).id || 0),
    merchant: (e.args as any).merchant,
    name: (e.args as any).name || "",
    price: (e.args as any).price || 0n,
    period: Number((e.args as any).period || 0),
  })).reverse();

  const periodLabel = (s: number) => {
    if (s >= 86400 * 30) return `${Math.round(s / 86400 / 30)}mo`;
    if (s >= 86400) return `${Math.round(s / 86400)}d`;
    return `${Math.round(s / 3600)}h`;
  };

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🔁</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Subscription</h2>
          <p className="opacity-60">Recurring payments. 3% burned per payment.</p>
        </div>

        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold">{totalPayments?.toString() || "0"}</p>
            <p className="text-xs opacity-60">Payments</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Burned 🔥</p>
          </div>
        </div>

        {address && needsApproval && (
          <button className="btn btn-warning w-full mb-6" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [SUB_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve CLAWD</button>
        )}

        {planList.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40"><p className="text-4xl mb-2">🔁</p><p>No plans yet.</p></div>
        ) : (
          <div className="space-y-3">
            {planList.map(p => (
              <div key={p.id} className="bg-base-200 rounded-xl p-4">
                <div className="flex justify-between items-center mb-1">
                  <span className="font-bold">{p.name}</span>
                  <span className="badge badge-sm">{periodLabel(p.period)}</span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-primary font-bold">{formatClawd(p.price)} CLAWD</span>
                  <Address address={p.merchant} />
                </div>
                {address && !needsApproval && (
                  <button className="btn btn-primary btn-sm mt-2" onClick={async () => { try { await writeSub({ functionName: "subscribe", args: [BigInt(p.id)] }); } catch {} }}>Subscribe</button>
                )}
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
