package nkpl

import java.nio.file.{Files, Path}

object StacKATKatchBenchmark {
  private def parse(line: String): NK = {
    var stack = List.empty[NK]
    for (token <- line.split(" ")) {
      stack = (token, stack) match {
        case ("zero", _) => Sum(Set.empty[NK]) :: stack
        case ("one", _) => Seq(Nil) :: stack
        case ("star", p :: rest) => Star(p) :: rest
        case ("seq", q :: p :: rest) => Seq(List(p, q)) :: rest
        case ("union", q :: p :: rest) => Sum(Set(p, q)) :: rest
        case _ =>
          val Array(op, field, value) = token.split(":"): @unchecked
          val f = field.toInt
          val v = value.toInt
          require(f == 0 && 0 <= v && v < 3)
          (op match {
            case "test" => Test(f, v)
            case "set" => Mut(f, v)
            case _ => throw new IllegalArgumentException(token)
          }) :: stack
      }
    }
    require(stack.size == 1)
    stack.head
  }

  def main(args: Array[String]): Unit = {
    val lines = Files.readAllLines(Path.of(args(0)))
    val warmup = args(1).toInt
    val samples = args(2).toInt
    println("case,sample,verdict,parse_ns,checker_ns")
    for (i <- 0 until lines.size()) {
      val Array(name, left, right) = lines.get(i).split("\t"): @unchecked
      for (iteration <- 0 until warmup + samples) {
        clearCaches()
        val parseStart = System.nanoTime()
        val p = parse(left)
        val q = parse(right)
        val start = System.nanoTime()
        val result = Bisim.bisim(p, q)
        val stop = System.nanoTime()
        if (iteration >= warmup)
          println(s"$name,${iteration - warmup},$result,${start - parseStart},${stop - start}")
      }
    }
  }
}
