import { Button, Typography } from '@mui/material';
import type { ReactNode } from 'react';
import { Link as RouterLink } from 'react-router-dom';

type PageHeaderProps = {
  title: string;
  description: string;
  eyebrow?: string;
  actions?: ReactNode;
};

type PageHeaderActionProps = {
  children: ReactNode;
  icon?: ReactNode;
  onClick?: () => void;
  to?: string;
  disabled?: boolean;
  variant?: 'primary' | 'secondary';
};

function PageHeaderAction({
  children,
  icon,
  onClick,
  to,
  disabled = false,
  variant = 'primary',
}: PageHeaderActionProps) {
  const isPrimary = variant === 'primary';
  const sx = {
    borderRadius: '0.625rem',
    px: 2,
    py: 1.15,
    fontSize: '0.875rem',
    fontWeight: 600,
    textTransform: 'none' as const,
    ...(isPrimary
      ? {
          color: 'var(--page-action-fg)',
          backgroundColor: 'var(--page-action-bg)',
          '&:hover': { backgroundColor: 'var(--page-action-hover)' },
        }
      : {
          color: 'var(--page-secondary-action-fg)',
          borderColor: 'var(--page-secondary-action-border)',
          '&:hover': {
            borderColor: 'var(--page-secondary-action-border)',
            backgroundColor: 'var(--page-secondary-action-hover)',
          },
        }),
  };
  const buttonProps = {
    disabled,
    startIcon: icon,
    variant: isPrimary ? ('contained' as const) : ('outlined' as const),
    sx,
  };

  if (to) {
    return (
      <Button component={RouterLink} to={to} {...buttonProps}>
        {children}
      </Button>
    );
  }

  return (
    <Button type="button" onClick={onClick} {...buttonProps}>
      {children}
    </Button>
  );
}

function PageHeader({ title, description, eyebrow, actions }: PageHeaderProps) {
  return (
    <header className="mb-7 flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
      <div className="min-w-0">
        {eyebrow && (
          <p className="mb-1 text-xs font-semibold uppercase tracking-wide text-emerald-700">
            {eyebrow}
          </p>
        )}
        <Typography
          component="h1"
          variant="h4"
          sx={{
            color: 'var(--page-title-color)',
            fontSize: { xs: '1.5rem', sm: '1.875rem' },
            fontWeight: 700,
            lineHeight: 1.25,
          }}
        >
          {title}
        </Typography>
        <Typography
          component="p"
          variant="body2"
          sx={{ mt: 0.5, color: 'var(--page-description-color)' }}
        >
          {description}
        </Typography>
      </div>
      {actions && (
        <div className="flex shrink-0 flex-wrap gap-2 sm:justify-end">
          {actions}
        </div>
      )}
    </header>
  );
}

export { PageHeaderAction };
export default PageHeader;
