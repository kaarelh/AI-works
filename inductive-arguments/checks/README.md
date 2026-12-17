# Verification record

Run `python3 -B checks/run.py` from the project directory with Python 3.10 or later. All checks are local, use the standard library and include their own inputs. Keep assertions enabled. [results.txt](results.txt) records the complete run used for this edition. Timing and the last digits of numerical results may vary across systems.

## What was checked

| Programs | Scope |
|---|---|
| [paired.py](paired.py) | Exact recursion for all 459,552 ordered comparisons with four leaves, surrogate values in {−1, 0, 1, 2}, distinct root masses ordered high to low and binary ground truth. Verifies both directional bounds and the endpoints of the quarter-width vote error band. Also checks 3,000 seeded deletion experiments and 5,050 rational instances of the sharp selection example. |
| [replay.py](replay.py) and [exact_checks.py](exact_checks.py) | Reference implementations and rational checks for replay, including a predictor patched on the disputed input, 180 sign games and 1,152 parity games. |
| [refresh.py](refresh.py) | Exact checks of the two-challenge bound for 68,704 small games and ten rank examples. The larger family uses a selection of test events. |
| [conditioning.py](conditioning.py) and [reserves.py](reserves.py) | Conditional error examples, a synthetic audit, numerical information bounds and optimization gaps for many answers. |
| [divisors.py](divisors.py) and [meet.py](meet.py) | Independent counts of 3,523,375 nonempty products by a residue recurrence and by matching two half-lists. The first script also computes the probability bounds. |
| [check.py](check.py) | Probability games, the prime residue example, binary circuits and first-return enumeration. |
| [check_transport.py](check_transport.py) and [check_example.py](check_example.py) | Fractional allocations, transcript checks and finite publication examples in technical chapters 02 and 04. |
| [minimaltrace.py](minimaltrace.py) | Exact binary ranks for the certificates in technical chapter 09, through a 16,384 by 16,384 matrix. |
| [verifytests.py](verifytests.py) | Numerical checks on product laws and selectively disclosed facts. |
| [mixture_demo.py](mixture_demo.py) | Two-round simulation in technical chapter 22. All 100 seeds recover both components. The observed median net gains are 607.55 and 1,015.79 bits. The example uses two specified strategies. |

The proof arguments are in the papers. These programs check finite examples, arithmetic and some extremal constructions. They do not establish the general theorems, test the reliability of a real argument generator, or measure the cost of finding useful explanations in large circuits.

## Editorial checks

The public edition was rebuilt from the included sources. Text extraction matched the three long volumes page for page. The short notes clarify the independence of the validation and prediction cases, the requirement that a fixed participant actually supply its model's splits within the message budget, and the fixed component indices in the general correction criterion. The previously separate chapter 22 simulation is included in the test runner.

These are AI-generated drafts with finite computational checks. No claim of independent human review, formal verification or priority is made.
