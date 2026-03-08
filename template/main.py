"""Main"""

import sys

# sys.setrecursionlimit(10**7)


def on_compile():
    """On compile"""


def main():
    """Main"""

    n = int(input())
    res = solve(n)
    print(res)


def solve(n: int) -> int:
    """Solve"""

    return n


if __name__ == "__main__":
    match sys.argv:
        case [_, "ONLINE_JUDGE"]:
            on_compile()
        case _:
            main()
