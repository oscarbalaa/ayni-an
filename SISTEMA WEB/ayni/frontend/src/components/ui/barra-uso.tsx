/** Barra de uso frente a un cupo: "2 212 / 3 000" */
export function BarraUso({
  etiqueta,
  usado,
  total,
  texto,
}: {
  etiqueta: string
  usado: number
  total: number
  texto: string
}) {
  return (
    <div className="flex flex-col gap-1.5">
      <div className="flex justify-between gap-3 text-sm font-bold">
        <span>{etiqueta}</span>
        <span>{texto}</span>
      </div>
      <div
        className="h-2 rounded-full bg-texto/8"
        role="progressbar"
        aria-label={`${etiqueta}: ${texto}`}
        aria-valuenow={Math.min(usado, total)}
        aria-valuemin={0}
        aria-valuemax={total}
      >
        <div
          className="h-full rounded-full bg-primario"
          style={{ width: `${total > 0 ? Math.min(100, (100 * usado) / total) : 0}%` }}
        />
      </div>
    </div>
  )
}
